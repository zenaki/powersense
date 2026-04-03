import * as Battery from "expo-battery";
import { Ionicons } from "@expo/vector-icons";
import React from "react";
import {
  FlatList,
  Platform,
  StyleSheet,
  Text,
  View,
} from "react-native";
import { useSafeAreaInsets } from "react-native-safe-area-context";
import { HistoryChart } from "@/components/HistoryChart";
import { useBattery, BatteryReading } from "@/context/BatteryContext";
import { useColors } from "@/hooks/useColors";

function formatTime(ts: number): string {
  const d = new Date(ts);
  return d.toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" });
}

function formatDate(ts: number): string {
  const d = new Date(ts);
  const today = new Date();
  const yesterday = new Date();
  yesterday.setDate(today.getDate() - 1);

  if (d.toDateString() === today.toDateString()) return "Today";
  if (d.toDateString() === yesterday.toDateString()) return "Yesterday";
  return d.toLocaleDateString([], { month: "short", day: "numeric" });
}

function getBatteryColor(level: number, colors: ReturnType<typeof useColors>) {
  if (level <= 10) return colors.batteryRed;
  if (level <= 25) return colors.batteryAmber;
  return colors.batteryGreen;
}

function ReadingRow({ item, colors }: { item: BatteryReading; colors: ReturnType<typeof useColors> }) {
  const isCharging =
    item.state === Battery.BatteryState.CHARGING ||
    item.state === Battery.BatteryState.FULL;
  const batteryColor = getBatteryColor(item.level, colors);

  return (
    <View style={[styles.row, { borderBottomColor: colors.border }]}>
      <View style={[styles.levelDot, { backgroundColor: batteryColor }]} />
      <View style={styles.rowLeft}>
        <Text style={[styles.rowLevel, { color: colors.foreground }]}>
          {item.level}%
        </Text>
        <Text style={[styles.rowWatts, { color: colors.mutedForeground }]}>
          ~{item.estimatedWatts.toFixed(1)} W
        </Text>
      </View>
      <View style={styles.rowRight}>
        {isCharging && (
          <Ionicons name="flash" size={12} color={colors.batteryGreen} />
        )}
        <Text style={[styles.rowTime, { color: colors.mutedForeground }]}>
          {formatTime(item.timestamp)}
        </Text>
      </View>
    </View>
  );
}

export default function HistoryScreen() {
  const colors = useColors();
  const insets = useSafeAreaInsets();
  const { history, isWebPlatform } = useBattery();

  const reversed = [...history].reverse();

  if (isWebPlatform) {
    return (
      <View
        style={[
          styles.webFallback,
          {
            backgroundColor: colors.background,
            paddingTop: insets.top + 67,
          },
        ]}
      >
        <Ionicons name="analytics-outline" size={48} color={colors.mutedForeground} />
        <Text style={[styles.webMsg, { color: colors.mutedForeground }]}>
          Open on a real device to see battery history
        </Text>
      </View>
    );
  }

  return (
    <FlatList
      data={reversed}
      keyExtractor={(item) => item.id}
      style={{ backgroundColor: colors.background }}
      contentContainerStyle={[
        styles.content,
        {
          paddingTop: insets.top + (Platform.OS === "web" ? 67 : 20),
          paddingBottom: insets.bottom + 100,
        },
      ]}
      scrollEnabled={reversed.length > 0}
      ListHeaderComponent={
        <View style={styles.header}>
          <Text style={[styles.heading, { color: colors.foreground }]}>
            History
          </Text>
          <HistoryChart history={history} height={150} />
          {history.length > 0 && (
            <Text style={[styles.count, { color: colors.mutedForeground }]}>
              {history.length} reading{history.length !== 1 ? "s" : ""} •{" "}
              {formatDate(history[0].timestamp)} – now
            </Text>
          )}
        </View>
      }
      ListEmptyComponent={
        <View style={styles.empty}>
          <Ionicons
            name="battery-half-outline"
            size={48}
            color={colors.mutedForeground}
          />
          <Text style={[styles.emptyTitle, { color: colors.foreground }]}>
            No readings yet
          </Text>
          <Text style={[styles.emptySubtitle, { color: colors.mutedForeground }]}>
            Battery snapshots are collected every 30 seconds
          </Text>
        </View>
      }
      renderItem={({ item }) => <ReadingRow item={item} colors={colors} />}
    />
  );
}

const styles = StyleSheet.create({
  webFallback: {
    flex: 1,
    alignItems: "center",
    justifyContent: "center",
    gap: 12,
    paddingHorizontal: 40,
  },
  webMsg: {
    fontSize: 15,
    fontFamily: "Inter_400Regular",
    textAlign: "center",
  },
  content: {
    paddingHorizontal: 20,
    gap: 0,
  },
  header: {
    gap: 12,
    marginBottom: 16,
  },
  heading: {
    fontSize: 28,
    fontFamily: "Inter_700Bold",
    letterSpacing: -0.5,
  },
  count: {
    fontSize: 12,
    fontFamily: "Inter_400Regular",
  },
  empty: {
    alignItems: "center",
    paddingTop: 60,
    gap: 10,
  },
  emptyTitle: {
    fontSize: 17,
    fontFamily: "Inter_600SemiBold",
  },
  emptySubtitle: {
    fontSize: 13,
    fontFamily: "Inter_400Regular",
    textAlign: "center",
    paddingHorizontal: 20,
  },
  row: {
    flexDirection: "row",
    alignItems: "center",
    paddingVertical: 12,
    borderBottomWidth: StyleSheet.hairlineWidth,
    gap: 12,
  },
  levelDot: {
    width: 8,
    height: 8,
    borderRadius: 4,
  },
  rowLeft: {
    flex: 1,
    flexDirection: "row",
    alignItems: "center",
    gap: 8,
  },
  rowLevel: {
    fontSize: 16,
    fontFamily: "Inter_600SemiBold",
  },
  rowWatts: {
    fontSize: 13,
    fontFamily: "Inter_400Regular",
  },
  rowRight: {
    flexDirection: "row",
    alignItems: "center",
    gap: 4,
  },
  rowTime: {
    fontSize: 12,
    fontFamily: "Inter_400Regular",
  },
});
