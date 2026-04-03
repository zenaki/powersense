import * as Battery from "expo-battery";
import * as Haptics from "expo-haptics";
import { Ionicons } from "@expo/vector-icons";
import React, { useEffect, useRef } from "react";
import {
  ActivityIndicator,
  Animated,
  Platform,
  ScrollView,
  StyleSheet,
  Text,
  TouchableOpacity,
  View,
} from "react-native";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import { BatteryGauge } from "@/components/BatteryGauge";
import { MetricCard } from "@/components/MetricCard";
import { useBattery } from "@/context/BatteryContext";
import { useColors } from "@/hooks/useColors";

function formatMinutes(mins: number | null): string {
  if (mins === null || !isFinite(mins) || mins <= 0) return "—";
  if (mins < 60) return `${Math.round(mins)}m`;
  return `${Math.floor(mins / 60)}h ${Math.round(mins % 60)}m`;
}

export default function DashboardScreen() {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const {
    currentLevel,
    currentState,
    lowPowerMode,
    estimatedWatts,
    timeToEmptyMinutes,
    timeToFullMinutes,
    isLoading,
    isWebPlatform,
  } = useBattery();

  const fadeAnim = useRef(new Animated.Value(0)).current;

  useEffect(() => {
    if (!isLoading) {
      Animated.timing(fadeAnim, {
        toValue: 1,
        duration: 600,
        useNativeDriver: true,
      }).start();
    }
  }, [isLoading]);

  const isCharging =
    currentState === Battery.BatteryState.CHARGING ||
    currentState === Battery.BatteryState.FULL;

  const batteryColor =
    currentLevel <= 10
      ? colors.batteryRed
      : currentLevel <= 25
      ? colors.batteryAmber
      : colors.batteryGreen;

  const timeLabel = isCharging
    ? formatMinutes(timeToFullMinutes)
    : formatMinutes(timeToEmptyMinutes);
  const timeLabelDesc = isCharging ? "Time to Full" : "Time to Empty";

  if (isWebPlatform) {
    return (
      <View
        style={[
          styles.webFallback,
          {
            backgroundColor: colors.background,
            paddingTop: insets.top + 67,
            paddingBottom: insets.bottom + 34,
          },
        ]}
      >
        <Ionicons name="phone-portrait" size={64} color={colors.mutedForeground} />
        <Text style={[styles.webTitle, { color: colors.foreground }]}>
          Open on Device
        </Text>
        <Text style={[styles.webSubtitle, { color: colors.mutedForeground }]}>
          Battery monitoring requires a real iPhone or Android device.
          Scan the QR code in the preview bar to open in Expo Go.
        </Text>
      </View>
    );
  }

  if (isLoading) {
    return (
      <View
        style={[styles.loading, { backgroundColor: colors.background }]}
      >
        <ActivityIndicator color={colors.primary} size="large" />
      </View>
    );
  }

  return (
    <Animated.ScrollView
      style={{ backgroundColor: colors.background, opacity: fadeAnim }}
      contentContainerStyle={[
        styles.content,
        {
          paddingTop: insets.top + (Platform.OS === "web" ? 67 : 20),
          paddingBottom: insets.bottom + 100,
        },
      ]}
      showsVerticalScrollIndicator={false}
    >
      {/* Header */}
      <View style={styles.header}>
        <Text style={[styles.heading, { color: colors.foreground }]}>
          PowerSense
        </Text>
        {lowPowerMode && (
          <View
            style={[
              styles.lpmBadge,
              { backgroundColor: colors.warning + "22", borderColor: colors.warning },
            ]}
          >
            <Ionicons name="battery-dead" size={12} color={colors.warning} />
            <Text style={[styles.lpmText, { color: colors.warning }]}>
              Low Power
            </Text>
          </View>
        )}
      </View>

      {/* Battery Gauge */}
      <View style={styles.gaugeSection}>
        <BatteryGauge level={currentLevel} state={currentState} size={220} />
      </View>

      {/* Alert banner */}
      {currentLevel <= 10 && !isCharging && (
        <View
          style={[
            styles.alertBanner,
            { backgroundColor: colors.batteryRed + "22", borderColor: colors.batteryRed },
          ]}
        >
          <Ionicons name="warning" size={18} color={colors.batteryRed} />
          <Text style={[styles.alertText, { color: colors.batteryRed }]}>
            Critical — plug in to charge
          </Text>
        </View>
      )}

      {/* Metrics row */}
      <View style={styles.metricsRow}>
        <MetricCard
          label={timeLabelDesc}
          value={timeLabel}
          accent={batteryColor}
          icon={
            <Ionicons
              name={isCharging ? "flash" : "time"}
              size={18}
              color={batteryColor}
            />
          }
        />
        <MetricCard
          label="Est. Power"
          value={estimatedWatts.toFixed(1)}
          unit="W"
          accent={colors.foreground}
          icon={
            <Ionicons name="pulse" size={18} color={colors.mutedForeground} />
          }
        />
      </View>

      {/* Second row */}
      <View style={styles.metricsRow}>
        <MetricCard
          label="Status"
          value={
            currentState === Battery.BatteryState.CHARGING
              ? "Charging"
              : currentState === Battery.BatteryState.FULL
              ? "Full"
              : currentState === Battery.BatteryState.UNPLUGGED
              ? "Discharging"
              : "Unknown"
          }
          icon={
            <Ionicons
              name={isCharging ? "flash-outline" : "battery-half-outline"}
              size={18}
              color={batteryColor}
            />
          }
          accent={batteryColor}
        />
        <MetricCard
          label="Mode"
          value={lowPowerMode ? "Low Power" : "Normal"}
          accent={lowPowerMode ? colors.warning : colors.foreground}
          icon={
            <Ionicons
              name={lowPowerMode ? "leaf" : "settings-outline"}
              size={18}
              color={lowPowerMode ? colors.warning : colors.mutedForeground}
            />
          }
        />
      </View>

      {/* Disclaimer */}
      <Text style={[styles.disclaimer, { color: colors.mutedForeground }]}>
        Power consumption is estimated from battery drain rate.
        iOS does not expose real watt data via public APIs.
      </Text>
    </Animated.ScrollView>
  );
}

const styles = StyleSheet.create({
  loading: {
    flex: 1,
    justifyContent: "center",
    alignItems: "center",
  },
  webFallback: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    paddingHorizontal: 40,
    gap: 16,
  },
  webTitle: {
    fontSize: 24,
    fontFamily: "Inter_700Bold",
    textAlign: "center",
  },
  webSubtitle: {
    fontSize: 15,
    fontFamily: "Inter_400Regular",
    textAlign: "center",
    lineHeight: 22,
  },
  content: {
    paddingHorizontal: 20,
    gap: 16,
  },
  header: {
    flexDirection: "row",
    alignItems: "center",
    gap: 10,
  },
  heading: {
    fontSize: 28,
    fontFamily: "Inter_700Bold",
    letterSpacing: -0.5,
    flex: 1,
  },
  lpmBadge: {
    flexDirection: "row",
    alignItems: "center",
    gap: 4,
    paddingHorizontal: 10,
    paddingVertical: 4,
    borderRadius: 20,
    borderWidth: 1,
  },
  lpmText: {
    fontSize: 11,
    fontFamily: "Inter_600SemiBold",
  },
  gaugeSection: {
    alignItems: "center",
    paddingVertical: 16,
  },
  alertBanner: {
    flexDirection: "row",
    alignItems: "center",
    gap: 8,
    borderRadius: 12,
    borderWidth: 1,
    paddingHorizontal: 16,
    paddingVertical: 10,
  },
  alertText: {
    fontSize: 14,
    fontFamily: "Inter_600SemiBold",
  },
  metricsRow: {
    flexDirection: "row",
    gap: 12,
  },
  disclaimer: {
    fontSize: 11,
    fontFamily: "Inter_400Regular",
    textAlign: "center",
    lineHeight: 16,
    paddingHorizontal: 10,
  },
});
