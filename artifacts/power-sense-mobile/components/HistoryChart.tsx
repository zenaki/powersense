import React, { useMemo } from "react";
import { ScrollView, StyleSheet, Text, View } from "react-native";
import * as Battery from "expo-battery";
import { useColors } from "@/hooks/useColors";
import { BatteryReading } from "@/context/BatteryContext";

interface HistoryChartProps {
  history: BatteryReading[];
  height?: number;
}

function getBatteryColor(level: number, colors: ReturnType<typeof useColors>) {
  if (level <= 10) return colors.batteryRed;
  if (level <= 25) return colors.batteryAmber;
  return colors.batteryGreen;
}

function formatTime(ts: number): string {
  const d = new Date(ts);
  const h = d.getHours();
  const m = d.getMinutes().toString().padStart(2, "0");
  const period = h >= 12 ? "PM" : "AM";
  return `${h % 12 || 12}:${m} ${period}`;
}

export function HistoryChart({ history, height = 140 }: HistoryChartProps) {
  const colors = useColors();

  const points = useMemo(() => {
    if (history.length < 2) return [];
    const recent = history.slice(-60);
    return recent;
  }, [history]);

  if (points.length < 2) {
    return (
      <View
        style={[
          styles.empty,
          { backgroundColor: colors.card, borderColor: colors.border, height },
        ]}
      >
        <Text style={[styles.emptyText, { color: colors.mutedForeground }]}>
          Collecting data…
        </Text>
        <Text style={[styles.emptySubtext, { color: colors.mutedForeground }]}>
          Battery history will appear here
        </Text>
      </View>
    );
  }

  const minLevel = Math.max(0, Math.min(...points.map((p) => p.level)) - 5);
  const maxLevel = Math.min(100, Math.max(...points.map((p) => p.level)) + 5);
  const range = maxLevel - minLevel || 10;

  // Build polyline segments
  const POINT_WIDTH = 6;
  const chartWidth = points.length * POINT_WIDTH;

  return (
    <View
      style={[
        styles.container,
        { backgroundColor: colors.card, borderColor: colors.border, height },
      ]}
    >
      {/* Y-axis labels */}
      <View style={styles.yAxis}>
        <Text style={[styles.axisLabel, { color: colors.mutedForeground }]}>
          {maxLevel}%
        </Text>
        <Text style={[styles.axisLabel, { color: colors.mutedForeground }]}>
          {Math.round((maxLevel + minLevel) / 2)}%
        </Text>
        <Text style={[styles.axisLabel, { color: colors.mutedForeground }]}>
          {minLevel}%
        </Text>
      </View>
      {/* Chart area */}
      <ScrollView
        horizontal
        showsHorizontalScrollIndicator={false}
        style={styles.scroll}
        contentContainerStyle={[
          styles.scrollContent,
          { width: Math.max(chartWidth, 200) },
        ]}
      >
        {/* Grid lines */}
        {[0, 0.5, 1].map((frac) => (
          <View
            key={frac}
            style={[
              styles.gridLine,
              {
                bottom: frac * (height - 48),
                borderColor: colors.border,
              },
            ]}
          />
        ))}
        {/* Bars */}
        {points.map((p, i) => {
          const normalizedHeight =
            ((p.level - minLevel) / range) * (height - 48);
          const barColor = getBatteryColor(p.level, colors);
          const isCharging =
            p.state === Battery.BatteryState.CHARGING ||
            p.state === Battery.BatteryState.FULL;
          return (
            <View
              key={p.id}
              style={[
                styles.barWrapper,
                { width: POINT_WIDTH, height: height - 48 },
              ]}
            >
              <View
                style={[
                  styles.bar,
                  {
                    height: normalizedHeight,
                    backgroundColor: barColor,
                    opacity: isCharging ? 1 : 0.8,
                    width: Math.max(2, POINT_WIDTH - 2),
                  },
                ]}
              />
            </View>
          );
        })}
      </ScrollView>
      {/* Time labels */}
      <View style={styles.timeRow}>
        {points.length > 0 && (
          <>
            <Text
              style={[styles.timeLabel, { color: colors.mutedForeground }]}
            >
              {formatTime(points[0].timestamp)}
            </Text>
            <Text
              style={[styles.timeLabel, { color: colors.mutedForeground }]}
            >
              {formatTime(points[points.length - 1].timestamp)}
            </Text>
          </>
        )}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    borderRadius: 16,
    borderWidth: 1,
    padding: 12,
    overflow: "hidden",
  },
  empty: {
    borderRadius: 16,
    borderWidth: 1,
    alignItems: "center",
    justifyContent: "center",
    gap: 4,
  },
  emptyText: {
    fontSize: 15,
    fontFamily: "Inter_600SemiBold",
  },
  emptySubtext: {
    fontSize: 12,
    fontFamily: "Inter_400Regular",
  },
  yAxis: {
    position: "absolute",
    left: 0,
    top: 8,
    bottom: 28,
    width: 32,
    justifyContent: "space-between",
    paddingVertical: 2,
    zIndex: 1,
  },
  axisLabel: {
    fontSize: 9,
    fontFamily: "Inter_500Medium",
    textAlign: "right",
  },
  scroll: {
    marginLeft: 36,
    marginBottom: 20,
  },
  scrollContent: {
    flexDirection: "row",
    alignItems: "flex-end",
    position: "relative",
  },
  gridLine: {
    position: "absolute",
    left: 0,
    right: 0,
    borderTopWidth: StyleSheet.hairlineWidth,
  },
  barWrapper: {
    justifyContent: "flex-end",
    alignItems: "center",
  },
  bar: {
    borderRadius: 2,
    minHeight: 2,
  },
  timeRow: {
    position: "absolute",
    bottom: 6,
    left: 40,
    right: 12,
    flexDirection: "row",
    justifyContent: "space-between",
  },
  timeLabel: {
    fontSize: 9,
    fontFamily: "Inter_400Regular",
  },
});
