import * as Haptics from "expo-haptics";
import { Ionicons } from "@expo/vector-icons";
import React from "react";
import {
  Alert,
  Platform,
  ScrollView,
  StyleSheet,
  Switch,
  Text,
  TouchableOpacity,
  View,
} from "react-native";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import { useBattery } from "@/context/BatteryContext";
import { useColors } from "@/hooks/useColors";

function SectionTitle({
  label,
  colors,
  marginTop = 8,
}: {
  label: string;
  colors: ReturnType<typeof useColors>;
  marginTop?: number;
}) {
  return (
    <Text
      style={[
        styles.sectionTitle,
        { color: colors.mutedForeground, marginTop },
      ]}
    >
      {label}
    </Text>
  );
}

function SettingRow({
  label,
  description,
  value,
  unit,
  onEdit,
  colors,
}: {
  label: string;
  description: string;
  value: string;
  unit: string;
  onEdit: () => void;
  colors: ReturnType<typeof useColors>;
}) {
  return (
    <TouchableOpacity
      style={[
        styles.settingRow,
        { backgroundColor: colors.card, borderColor: colors.border },
      ]}
      onPress={onEdit}
      activeOpacity={0.7}
    >
      <View style={styles.settingLeft}>
        <Text style={[styles.settingLabel, { color: colors.foreground }]}>
          {label}
        </Text>
        <Text style={[styles.settingDesc, { color: colors.mutedForeground }]}>
          {description}
        </Text>
      </View>
      <View style={styles.settingRight}>
        <Text style={[styles.settingValue, { color: colors.primary }]}>
          {value}
          <Text style={[styles.settingUnit, { color: colors.mutedForeground }]}>
            {" "}
            {unit}
          </Text>
        </Text>
        <Ionicons
          name="chevron-forward"
          size={16}
          color={colors.mutedForeground}
        />
      </View>
    </TouchableOpacity>
  );
}

function ToggleRow({
  icon,
  iconColor,
  label,
  description,
  value,
  onToggle,
  colors,
  disabled,
}: {
  icon: string;
  iconColor: string;
  label: string;
  description: string;
  value: boolean;
  onToggle: (v: boolean) => void;
  colors: ReturnType<typeof useColors>;
  disabled?: boolean;
}) {
  return (
    <View
      style={[
        styles.toggleRow,
        { backgroundColor: colors.card, borderColor: colors.border },
      ]}
    >
      <View
        style={[styles.toggleIconWrap, { backgroundColor: iconColor + "20" }]}
      >
        <Ionicons name={icon as any} size={18} color={iconColor} />
      </View>
      <View style={styles.toggleLeft}>
        <Text
          style={[
            styles.settingLabel,
            { color: disabled ? colors.mutedForeground : colors.foreground },
          ]}
        >
          {label}
        </Text>
        <Text style={[styles.settingDesc, { color: colors.mutedForeground }]}>
          {description}
        </Text>
      </View>
      <Switch
        value={value}
        onValueChange={onToggle}
        disabled={disabled}
        trackColor={{ false: colors.border, true: iconColor + "88" }}
        thumbColor={value ? iconColor : colors.mutedForeground}
        ios_backgroundColor={colors.border}
      />
    </View>
  );
}

export default function SettingsScreen() {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const {
    lowBatteryThreshold,
    highDrainThreshold,
    setLowBatteryThreshold,
    setHighDrainThreshold,
    clearHistory,
    history,
    realtimeMonitoring,
    setRealtimeMonitoring,
    isWebPlatform,
  } = useBattery();

  function promptEdit(
    title: string,
    current: number,
    min: number,
    max: number,
    unit: string,
    onSave: (v: number) => void
  ) {
    if (Platform.OS === "web") {
      const raw = window.prompt(`${title} (${min}–${max} ${unit}):`, String(current));
      if (raw === null) return;
      const parsed = parseFloat(raw);
      if (isNaN(parsed) || parsed < min || parsed > max) {
        alert(`Please enter a value between ${min} and ${max}.`);
        return;
      }
      onSave(parsed);
      return;
    }
    Alert.prompt(
      title,
      `Enter a value between ${min} and ${max} ${unit}`,
      (raw) => {
        if (!raw) return;
        const parsed = parseFloat(raw);
        if (isNaN(parsed) || parsed < min || parsed > max) {
          Alert.alert("Invalid", `Must be between ${min} and ${max}`);
          return;
        }
        Haptics.notificationAsync(Haptics.NotificationFeedbackType.Success);
        onSave(parsed);
      },
      "plain-text",
      String(current),
      "decimal-pad"
    );
  }

  function handleClearHistory() {
    if (Platform.OS === "web") {
      if (window.confirm("Clear all battery history? This cannot be undone.")) {
        clearHistory();
      }
      return;
    }
    Alert.alert(
      "Clear History",
      `This will delete all ${history.length} readings. This cannot be undone.`,
      [
        { text: "Cancel", style: "cancel" },
        {
          text: "Clear",
          style: "destructive",
          onPress: () => {
            Haptics.notificationAsync(Haptics.NotificationFeedbackType.Warning);
            clearHistory();
          },
        },
      ]
    );
  }

  async function handleToggleMonitoring(enabled: boolean) {
    if (Platform.OS !== "web") {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    }
    await setRealtimeMonitoring(enabled);
    if (enabled) {
      if (Platform.OS !== "web") {
        Alert.alert(
          "Live Monitoring On",
          "Battery status will appear in your notification tray and update every 30 seconds.",
          [{ text: "OK" }]
        );
      }
    }
  }

  return (
    <ScrollView
      style={{ backgroundColor: colors.background }}
      contentContainerStyle={[
        styles.content,
        {
          paddingTop: insets.top + (Platform.OS === "web" ? 67 : 20),
          paddingBottom: insets.bottom + 100,
        },
      ]}
      showsVerticalScrollIndicator={false}
    >
      <Text style={[styles.heading, { color: colors.foreground }]}>
        Settings
      </Text>

      {/* Notifications section */}
      <SectionTitle label="NOTIFICATIONS" colors={colors} marginTop={0} />

      <ToggleRow
        icon="notifications"
        iconColor={colors.primary}
        label="Live Monitoring"
        description={
          isWebPlatform
            ? "Open on device to enable notification monitoring"
            : realtimeMonitoring
            ? "Showing live battery status in notification tray"
            : "Show battery level & power draw in notification tray"
        }
        value={realtimeMonitoring}
        onToggle={handleToggleMonitoring}
        colors={colors}
        disabled={isWebPlatform}
      />

      {realtimeMonitoring && !isWebPlatform && (
        <View
          style={[
            styles.previewCard,
            { backgroundColor: colors.card, borderColor: colors.primary + "40" },
          ]}
        >
          <View style={styles.previewHeader}>
            <Ionicons name="phone-portrait-outline" size={14} color={colors.primary} />
            <Text style={[styles.previewTitle, { color: colors.primary }]}>
              Notification Preview
            </Text>
          </View>
          <View style={styles.previewNotif}>
            <View style={styles.previewNotifLeft}>
              <Text style={[styles.previewApp, { color: colors.mutedForeground }]}>
                PowerSense
              </Text>
              <Text style={[styles.previewNotifTitle, { color: colors.foreground }]}>
                ⚡ PowerSense — Battery Status
              </Text>
              <Text style={[styles.previewNotifBody, { color: colors.mutedForeground }]}>
                Updates every 30 seconds in your notification tray
              </Text>
            </View>
          </View>
        </View>
      )}

      {/* Alert Thresholds section */}
      <SectionTitle label="ALERT THRESHOLDS" colors={colors} marginTop={24} />

      <SettingRow
        label="Low Battery"
        description="Warn when battery falls below this level"
        value={String(lowBatteryThreshold)}
        unit="%"
        onEdit={() =>
          promptEdit(
            "Low Battery Threshold",
            lowBatteryThreshold,
            5,
            50,
            "%",
            setLowBatteryThreshold
          )
        }
        colors={colors}
      />
      <SettingRow
        label="High Drain"
        description="Warn when estimated power exceeds this rate"
        value={String(highDrainThreshold)}
        unit="W"
        onEdit={() =>
          promptEdit(
            "High Drain Threshold",
            highDrainThreshold,
            1,
            15,
            "W",
            setHighDrainThreshold
          )
        }
        colors={colors}
      />

      {/* Data section */}
      <SectionTitle label="DATA" colors={colors} marginTop={24} />

      <View
        style={[
          styles.infoRow,
          { backgroundColor: colors.card, borderColor: colors.border },
        ]}
      >
        <Text style={[styles.infoLabel, { color: colors.foreground }]}>
          History readings
        </Text>
        <Text style={[styles.infoValue, { color: colors.mutedForeground }]}>
          {history.length}
        </Text>
      </View>

      <TouchableOpacity
        style={[
          styles.dangerButton,
          {
            backgroundColor: colors.destructive + "18",
            borderColor: colors.destructive,
          },
        ]}
        onPress={handleClearHistory}
        activeOpacity={0.7}
        disabled={history.length === 0}
      >
        <Ionicons name="trash-outline" size={18} color={colors.destructive} />
        <Text style={[styles.dangerText, { color: colors.destructive }]}>
          Clear History
        </Text>
      </TouchableOpacity>

      {/* About */}
      <SectionTitle label="ABOUT" colors={colors} marginTop={24} />

      <View
        style={[
          styles.aboutCard,
          { backgroundColor: colors.card, borderColor: colors.border },
        ]}
      >
        <Text style={[styles.aboutTitle, { color: colors.foreground }]}>
          PowerSense
        </Text>
        <Text style={[styles.aboutVersion, { color: colors.mutedForeground }]}>
          Version 1.0.0
        </Text>
        <Text style={[styles.aboutDesc, { color: colors.mutedForeground }]}>
          Battery level, charge state, and low-power mode are read from real
          device APIs. Power draw (watts) is estimated from the observed drain
          rate and iPhone's ~13.2 Wh battery capacity. iOS does not expose true
          watt data via public APIs.
        </Text>
        <View style={[styles.aboutDivider, { backgroundColor: colors.border }]} />
        <View style={styles.aboutFeatureRow}>
          <Ionicons name="notifications-outline" size={14} color={colors.primary} />
          <Text style={[styles.aboutFeatureText, { color: colors.mutedForeground }]}>
            Live Monitoring posts battery status to your notification tray, updating
            every 30 seconds while the app is active.
          </Text>
        </View>
      </View>
    </ScrollView>
  );
}

const styles = StyleSheet.create({
  content: {
    paddingHorizontal: 20,
    gap: 10,
  },
  heading: {
    fontSize: 28,
    fontFamily: "Inter_700Bold",
    letterSpacing: -0.5,
    marginBottom: 8,
  },
  sectionTitle: {
    fontSize: 11,
    fontFamily: "Inter_600SemiBold",
    letterSpacing: 1,
    marginBottom: 2,
  },
  toggleRow: {
    flexDirection: "row",
    alignItems: "center",
    borderRadius: 14,
    borderWidth: 1,
    padding: 14,
    gap: 12,
  },
  toggleIconWrap: {
    width: 36,
    height: 36,
    borderRadius: 10,
    alignItems: "center",
    justifyContent: "center",
  },
  toggleLeft: {
    flex: 1,
    gap: 2,
  },
  previewCard: {
    borderRadius: 14,
    borderWidth: 1,
    padding: 14,
    gap: 10,
    marginTop: -4,
  },
  previewHeader: {
    flexDirection: "row",
    alignItems: "center",
    gap: 6,
  },
  previewTitle: {
    fontSize: 11,
    fontFamily: "Inter_600SemiBold",
    letterSpacing: 0.5,
  },
  previewNotif: {
    flexDirection: "row",
    alignItems: "flex-start",
    gap: 10,
  },
  previewNotifLeft: {
    flex: 1,
    gap: 2,
  },
  previewApp: {
    fontSize: 10,
    fontFamily: "Inter_600SemiBold",
    letterSpacing: 0.3,
    textTransform: "uppercase",
  },
  previewNotifTitle: {
    fontSize: 13,
    fontFamily: "Inter_600SemiBold",
  },
  previewNotifBody: {
    fontSize: 12,
    fontFamily: "Inter_400Regular",
    lineHeight: 16,
  },
  settingRow: {
    flexDirection: "row",
    alignItems: "center",
    borderRadius: 14,
    borderWidth: 1,
    padding: 16,
    gap: 12,
  },
  settingLeft: {
    flex: 1,
    gap: 2,
  },
  settingLabel: {
    fontSize: 15,
    fontFamily: "Inter_600SemiBold",
  },
  settingDesc: {
    fontSize: 12,
    fontFamily: "Inter_400Regular",
    lineHeight: 16,
  },
  settingRight: {
    flexDirection: "row",
    alignItems: "center",
    gap: 4,
  },
  settingValue: {
    fontSize: 17,
    fontFamily: "Inter_700Bold",
  },
  settingUnit: {
    fontSize: 13,
    fontFamily: "Inter_400Regular",
  },
  infoRow: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "space-between",
    borderRadius: 14,
    borderWidth: 1,
    padding: 16,
  },
  infoLabel: {
    fontSize: 15,
    fontFamily: "Inter_500Medium",
  },
  infoValue: {
    fontSize: 15,
    fontFamily: "Inter_600SemiBold",
  },
  dangerButton: {
    flexDirection: "row",
    alignItems: "center",
    justifyContent: "center",
    gap: 8,
    borderRadius: 14,
    borderWidth: 1,
    padding: 14,
  },
  dangerText: {
    fontSize: 15,
    fontFamily: "Inter_600SemiBold",
  },
  aboutCard: {
    borderRadius: 14,
    borderWidth: 1,
    padding: 16,
    gap: 6,
  },
  aboutTitle: {
    fontSize: 16,
    fontFamily: "Inter_700Bold",
  },
  aboutVersion: {
    fontSize: 12,
    fontFamily: "Inter_400Regular",
  },
  aboutDesc: {
    fontSize: 12,
    fontFamily: "Inter_400Regular",
    lineHeight: 18,
    marginTop: 4,
  },
  aboutDivider: {
    height: 1,
    marginVertical: 4,
  },
  aboutFeatureRow: {
    flexDirection: "row",
    gap: 8,
    alignItems: "flex-start",
  },
  aboutFeatureText: {
    flex: 1,
    fontSize: 12,
    fontFamily: "Inter_400Regular",
    lineHeight: 18,
  },
});
