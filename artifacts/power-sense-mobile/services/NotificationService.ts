import * as Battery from "expo-battery";
import * as Notifications from "expo-notifications";
import { Platform } from "react-native";

const MONITORING_ID = "powersense-live-monitor";
const CHANNEL_ID = "powersense-live";

Notifications.setNotificationHandler({
  handleNotification: async () => ({
    shouldShowAlert: false,
    shouldPlaySound: false,
    shouldSetBadge: false,
    shouldShowBanner: false,
    shouldShowList: false,
  }),
});

export async function setupNotificationChannel(): Promise<void> {
  if (Platform.OS !== "android") return;
  await Notifications.setNotificationChannelAsync(CHANNEL_ID, {
    name: "Live Battery Monitor",
    importance: Notifications.AndroidImportance.LOW,
    description: "Persistent real-time battery status in notification tray",
    sound: null,
    vibrationPattern: null,
    enableLights: false,
    showBadge: false,
    lockscreenVisibility:
      Notifications.AndroidNotificationVisibility.PUBLIC,
  });
}

export async function requestNotificationPermission(): Promise<boolean> {
  if (Platform.OS === "web") return false;
  const { status: existing } = await Notifications.getPermissionsAsync();
  if (existing === "granted") return true;
  const { status } = await Notifications.requestPermissionsAsync({
    ios: {
      allowAlert: true,
      allowBadge: false,
      allowSound: false,
    },
  });
  return status === "granted";
}

function batteryStateLabel(state: Battery.BatteryState): string {
  switch (state) {
    case Battery.BatteryState.CHARGING:
      return "Charging";
    case Battery.BatteryState.FULL:
      return "Full";
    case Battery.BatteryState.UNPLUGGED:
      return "Discharging";
    default:
      return "Unknown";
  }
}

function batteryIcon(state: Battery.BatteryState, level: number): string {
  if (state === Battery.BatteryState.CHARGING || state === Battery.BatteryState.FULL) {
    return "⚡";
  }
  if (level <= 10) return "🪫";
  if (level <= 25) return "🔋";
  return "🔋";
}

function formatTime(minutes: number | null): string {
  if (minutes === null || minutes <= 0) return "";
  const h = Math.floor(minutes / 60);
  const m = Math.round(minutes % 60);
  if (h === 0) return ` · ${m}m left`;
  return ` · ${h}h ${m}m left`;
}

export async function postLiveMonitorNotification(
  level: number,
  state: Battery.BatteryState,
  watts: number,
  lowPowerMode: boolean,
  timeToEmptyMinutes: number | null,
  timeToFullMinutes: number | null
): Promise<void> {
  if (Platform.OS === "web") return;

  const icon = batteryIcon(state, level);
  const stateLabel = batteryStateLabel(state);
  const timeStr =
    state === Battery.BatteryState.CHARGING
      ? formatTime(timeToFullMinutes)
      : formatTime(timeToEmptyMinutes);
  const lpmBadge = lowPowerMode ? " · Low Power" : "";

  const title = `${icon} PowerSense — ${level}% ${stateLabel}`;
  const body =
    `${watts.toFixed(1)} W${timeStr}${lpmBadge}`;

  const isAndroid = Platform.OS === "android";

  await Notifications.scheduleNotificationAsync({
    identifier: MONITORING_ID,
    content: {
      title,
      body,
      data: { type: "live-monitor" },
      ...(isAndroid
        ? {
            sticky: true,
            ongoing: true,
            autoDismiss: false,
            priority: Notifications.AndroidNotificationPriority.LOW,
            color: level <= 10 ? "#EF4444" : level <= 25 ? "#F59E0B" : "#00E676",
          }
        : {
            interruptionLevel: "passive" as const,
          }),
    },
    trigger: null,
  });
}

export async function cancelLiveMonitorNotification(): Promise<void> {
  if (Platform.OS === "web") return;
  await Notifications.dismissNotificationAsync(MONITORING_ID).catch(() => {});
  await Notifications.cancelScheduledNotificationAsync(MONITORING_ID).catch(
    () => {}
  );
}

export async function isMonitoringEnabled(): Promise<boolean> {
  if (Platform.OS === "web") return false;
  const scheduled = await Notifications.getAllScheduledNotificationsAsync();
  const presented = await Notifications.getPresentedNotificationsAsync();
  return (
    scheduled.some((n) => n.identifier === MONITORING_ID) ||
    presented.some((n) => n.request.identifier === MONITORING_ID)
  );
}
