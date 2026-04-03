import AsyncStorage from "@react-native-async-storage/async-storage";
import * as Battery from "expo-battery";
import React, {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useRef,
  useState,
} from "react";
import { Platform } from "react-native";
import {
  cancelLiveMonitorNotification,
  postLiveMonitorNotification,
  requestNotificationPermission,
  setupNotificationChannel,
} from "@/services/NotificationService";

export interface BatteryReading {
  id: string;
  timestamp: number;
  level: number;
  state: Battery.BatteryState;
  lowPowerMode: boolean;
  estimatedWatts: number;
}

interface BatteryContextValue {
  currentLevel: number;
  currentState: Battery.BatteryState;
  lowPowerMode: boolean;
  estimatedWatts: number;
  timeToEmptyMinutes: number | null;
  timeToFullMinutes: number | null;
  history: BatteryReading[];
  isLoading: boolean;
  isWebPlatform: boolean;
  lowBatteryThreshold: number;
  highDrainThreshold: number;
  realtimeMonitoring: boolean;
  notificationPermission: boolean;
  setLowBatteryThreshold: (v: number) => void;
  setHighDrainThreshold: (v: number) => void;
  setRealtimeMonitoring: (v: boolean) => Promise<void>;
  clearHistory: () => void;
}

const BatteryContext = createContext<BatteryContextValue | null>(null);

const BATTERY_CAPACITY_WH = 13.2;
const STORAGE_KEY = "@powersense_history_v1";
const SETTINGS_KEY = "@powersense_settings_v1";
const MAX_HISTORY = 200;
const SAMPLE_INTERVAL_MS = 30_000;

function generateId(): string {
  return Date.now().toString(36) + Math.random().toString(36).slice(2, 8);
}

function estimateWatts(
  readings: BatteryReading[],
  currentLevel: number,
  currentState: Battery.BatteryState
): number {
  if (readings.length < 2) {
    return currentState === Battery.BatteryState.CHARGING ? 5.5 : 2.2;
  }
  const oldest = readings[0];
  const newest = readings[readings.length - 1];
  const elapsedHours =
    (newest.timestamp - oldest.timestamp) / (1000 * 3600);
  if (elapsedHours < 1 / 120) {
    return newest.estimatedWatts || 2.2;
  }
  const delta = Math.abs(currentLevel - oldest.level) / 100;
  if (delta === 0) return newest.estimatedWatts || 2.2;
  const raw = (delta * BATTERY_CAPACITY_WH) / elapsedHours;
  return Math.min(Math.max(raw, 0.3), 20);
}

export function BatteryProvider({ children }: { children: React.ReactNode }) {
  const isWeb = Platform.OS === "web";

  const [currentLevel, setCurrentLevel] = useState(100);
  const [currentState, setCurrentState] = useState(Battery.BatteryState.UNKNOWN);
  const [lowPowerMode, setLowPowerMode] = useState(false);
  const [estimatedWatts, setEstimatedWatts] = useState(2.2);
  const [history, setHistory] = useState<BatteryReading[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [lowBatteryThreshold, setLowBatteryThresholdState] = useState(20);
  const [highDrainThreshold, setHighDrainThresholdState] = useState(2.0);
  const [realtimeMonitoring, setRealtimeMonitoringState] = useState(false);
  const [notificationPermission, setNotificationPermission] = useState(false);

  const historyRef = useRef<BatteryReading[]>([]);
  const wattsRef = useRef(2.2);
  const realtimeRef = useRef(false);
  const timeToEmptyRef = useRef<number | null>(null);
  const timeToFullRef = useRef<number | null>(null);

  // Keep refs in sync so callbacks can access latest without stale closure
  useEffect(() => {
    wattsRef.current = estimatedWatts;
  }, [estimatedWatts]);
  useEffect(() => {
    realtimeRef.current = realtimeMonitoring;
  }, [realtimeMonitoring]);

  // Load persisted history + settings
  useEffect(() => {
    (async () => {
      try {
        const [raw, settings] = await Promise.all([
          AsyncStorage.getItem(STORAGE_KEY),
          AsyncStorage.getItem(SETTINGS_KEY),
        ]);
        if (raw) {
          const parsed: BatteryReading[] = JSON.parse(raw);
          historyRef.current = parsed;
          setHistory(parsed);
        }
        if (settings) {
          const s = JSON.parse(settings);
          if (s.lowBatteryThreshold)
            setLowBatteryThresholdState(s.lowBatteryThreshold);
          if (s.highDrainThreshold)
            setHighDrainThresholdState(s.highDrainThreshold);
          if (s.realtimeMonitoring) {
            setRealtimeMonitoringState(true);
            realtimeRef.current = true;
          }
        }
      } catch {
        // ignore
      } finally {
        setIsLoading(false);
      }
    })();
  }, []);

  // Setup notification channel once on mount (Android)
  useEffect(() => {
    if (!isWeb) {
      setupNotificationChannel();
    }
  }, [isWeb]);

  const persistHistory = useCallback(async (readings: BatteryReading[]) => {
    try {
      await AsyncStorage.setItem(STORAGE_KEY, JSON.stringify(readings));
    } catch {}
  }, []);

  const pushNotification = useCallback(
    (
      level: number,
      state: Battery.BatteryState,
      watts: number,
      lpm: boolean,
      tte: number | null,
      ttf: number | null
    ) => {
      if (!realtimeRef.current || isWeb) return;
      postLiveMonitorNotification(level, state, watts, lpm, tte, ttf).catch(
        () => {}
      );
    },
    [isWeb]
  );

  const addReading = useCallback(
    (
      level: number,
      state: Battery.BatteryState,
      lpm: boolean,
      tte?: number | null,
      ttf?: number | null
    ) => {
      const recent = historyRef.current.slice(-10);
      const watts = estimateWatts(recent, level, state);
      const smoothed = 0.3 * watts + 0.7 * wattsRef.current;
      setEstimatedWatts(smoothed);
      wattsRef.current = smoothed;

      const reading: BatteryReading = {
        id: generateId(),
        timestamp: Date.now(),
        level,
        state,
        lowPowerMode: lpm,
        estimatedWatts: watts,
      };

      const updated = [...historyRef.current, reading].slice(-MAX_HISTORY);
      historyRef.current = updated;
      setHistory([...updated]);
      persistHistory(updated);

      pushNotification(
        level,
        state,
        smoothed,
        lpm,
        tte ?? timeToEmptyRef.current,
        ttf ?? timeToFullRef.current
      );
    },
    [persistHistory, pushNotification]
  );

  // Subscribe to battery events
  useEffect(() => {
    if (isWeb) return;

    let levelSub: Battery.Subscription | null = null;
    let stateSub: Battery.Subscription | null = null;
    let lpmSub: Battery.Subscription | null = null;

    (async () => {
      const [lvl, state, lpm] = await Promise.all([
        Battery.getBatteryLevelAsync(),
        Battery.getBatteryStateAsync(),
        Battery.isLowPowerModeEnabledAsync(),
      ]);
      const pct = Math.round(lvl * 100);
      setCurrentLevel(pct);
      setCurrentState(state);
      setLowPowerMode(lpm);
      addReading(pct, state, lpm);
    })();

    levelSub = Battery.addBatteryLevelListener(({ batteryLevel }) => {
      const pct = Math.round(batteryLevel * 100);
      setCurrentLevel(pct);
    });

    stateSub = Battery.addBatteryStateListener(({ batteryState }) => {
      setCurrentState(batteryState);
    });

    lpmSub = Battery.addLowPowerModeListener(({ lowPowerMode: lpm }) => {
      setLowPowerMode(lpm);
    });

    const interval = setInterval(async () => {
      const [lvl, state, lpm] = await Promise.all([
        Battery.getBatteryLevelAsync(),
        Battery.getBatteryStateAsync(),
        Battery.isLowPowerModeEnabledAsync(),
      ]);
      const pct = Math.round(lvl * 100);
      setCurrentLevel(pct);
      setCurrentState(state);
      setLowPowerMode(lpm);
      addReading(pct, state, lpm);
    }, SAMPLE_INTERVAL_MS);

    return () => {
      levelSub?.remove();
      stateSub?.remove();
      lpmSub?.remove();
      clearInterval(interval);
    };
  }, [isWeb, addReading]);

  const timeToEmptyMinutes = React.useMemo(() => {
    if (
      currentState === Battery.BatteryState.CHARGING ||
      currentState === Battery.BatteryState.FULL
    )
      return null;
    if (history.length < 2) return null;
    const recent = history.slice(-5);
    const oldest = recent[0];
    const newest = recent[recent.length - 1];
    const elapsed = newest.timestamp - oldest.timestamp;
    if (elapsed < 10000) return null;
    const deltaLevel = oldest.level - newest.level;
    if (deltaLevel <= 0) return null;
    const ratePerMs = deltaLevel / elapsed;
    const result = currentLevel / ratePerMs / 60000;
    timeToEmptyRef.current = result;
    return result;
  }, [currentLevel, currentState, history]);

  const timeToFullMinutes = React.useMemo(() => {
    if (currentState !== Battery.BatteryState.CHARGING) return null;
    if (history.length < 2) return null;
    const recent = history.slice(-5);
    const oldest = recent[0];
    const newest = recent[recent.length - 1];
    const elapsed = newest.timestamp - oldest.timestamp;
    if (elapsed < 10000) return null;
    const deltaLevel = newest.level - oldest.level;
    if (deltaLevel <= 0) return null;
    const ratePerMs = deltaLevel / elapsed;
    const result = (100 - currentLevel) / ratePerMs / 60000;
    timeToFullRef.current = result;
    return result;
  }, [currentLevel, currentState, history]);

  const setLowBatteryThreshold = useCallback(async (v: number) => {
    setLowBatteryThresholdState(v);
    try {
      const s = await AsyncStorage.getItem(SETTINGS_KEY);
      const current = s ? JSON.parse(s) : {};
      await AsyncStorage.setItem(
        SETTINGS_KEY,
        JSON.stringify({ ...current, lowBatteryThreshold: v })
      );
    } catch {}
  }, []);

  const setHighDrainThreshold = useCallback(async (v: number) => {
    setHighDrainThresholdState(v);
    try {
      const s = await AsyncStorage.getItem(SETTINGS_KEY);
      const current = s ? JSON.parse(s) : {};
      await AsyncStorage.setItem(
        SETTINGS_KEY,
        JSON.stringify({ ...current, highDrainThreshold: v })
      );
    } catch {}
  }, []);

  const setRealtimeMonitoring = useCallback(
    async (enabled: boolean) => {
      if (isWeb) return;

      if (enabled) {
        const granted = await requestNotificationPermission();
        setNotificationPermission(granted);
        if (!granted) return;

        setRealtimeMonitoringState(true);
        realtimeRef.current = true;

        // Post immediately with current data
        postLiveMonitorNotification(
          currentLevel,
          currentState,
          wattsRef.current,
          lowPowerMode,
          timeToEmptyRef.current,
          timeToFullRef.current
        ).catch(() => {});
      } else {
        setRealtimeMonitoringState(false);
        realtimeRef.current = false;
        await cancelLiveMonitorNotification();
      }

      try {
        const s = await AsyncStorage.getItem(SETTINGS_KEY);
        const current = s ? JSON.parse(s) : {};
        await AsyncStorage.setItem(
          SETTINGS_KEY,
          JSON.stringify({ ...current, realtimeMonitoring: enabled })
        );
      } catch {}
    },
    [isWeb, currentLevel, currentState, lowPowerMode]
  );

  const clearHistory = useCallback(async () => {
    historyRef.current = [];
    setHistory([]);
    try {
      await AsyncStorage.removeItem(STORAGE_KEY);
    } catch {}
  }, []);

  return (
    <BatteryContext.Provider
      value={{
        currentLevel,
        currentState,
        lowPowerMode,
        estimatedWatts,
        timeToEmptyMinutes,
        timeToFullMinutes,
        history,
        isLoading,
        isWebPlatform: isWeb,
        lowBatteryThreshold,
        highDrainThreshold,
        realtimeMonitoring,
        notificationPermission,
        setLowBatteryThreshold,
        setHighDrainThreshold,
        setRealtimeMonitoring,
        clearHistory,
      }}
    >
      {children}
    </BatteryContext.Provider>
  );
}

export function useBattery(): BatteryContextValue {
  const ctx = useContext(BatteryContext);
  if (!ctx) throw new Error("useBattery must be used within BatteryProvider");
  return ctx;
}
