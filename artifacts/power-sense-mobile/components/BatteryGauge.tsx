import * as Battery from "expo-battery";
import React, { useEffect, useRef } from "react";
import { Animated, StyleSheet, Text, View } from "react-native";
import { useColors } from "@/hooks/useColors";

interface BatteryGaugeProps {
  level: number; // 0–100
  state: Battery.BatteryState;
  size?: number;
}

function getBatteryColor(level: number, colors: ReturnType<typeof useColors>) {
  if (level <= 10) return colors.batteryRed;
  if (level <= 25) return colors.batteryAmber;
  return colors.batteryGreen;
}

export function BatteryGauge({ level, state, size = 200 }: BatteryGaugeProps) {
  const colors = useColors();
  const fillAnim = useRef(new Animated.Value(level)).current;
  const pulseAnim = useRef(new Animated.Value(1)).current;

  const isCharging =
    state === Battery.BatteryState.CHARGING ||
    state === Battery.BatteryState.FULL;
  const batteryColor = getBatteryColor(level, colors);

  useEffect(() => {
    Animated.timing(fillAnim, {
      toValue: level,
      duration: 800,
      useNativeDriver: false,
    }).start();
  }, [level]);

  useEffect(() => {
    if (!isCharging) {
      pulseAnim.setValue(1);
      return;
    }
    const pulse = Animated.loop(
      Animated.sequence([
        Animated.timing(pulseAnim, {
          toValue: 1.04,
          duration: 900,
          useNativeDriver: true,
        }),
        Animated.timing(pulseAnim, {
          toValue: 1,
          duration: 900,
          useNativeDriver: true,
        }),
      ])
    );
    pulse.start();
    return () => pulse.stop();
  }, [isCharging]);

  const fillHeight = fillAnim.interpolate({
    inputRange: [0, 100],
    outputRange: ["0%", "100%"],
    extrapolate: "clamp",
  });

  const stateLabel =
    state === Battery.BatteryState.CHARGING
      ? "Charging"
      : state === Battery.BatteryState.FULL
      ? "Full"
      : state === Battery.BatteryState.UNPLUGGED
      ? "On Battery"
      : "Unknown";

  return (
    <Animated.View
      style={[
        styles.wrapper,
        { width: size, height: size },
        { transform: [{ scale: pulseAnim }] },
      ]}
    >
      {/* Outer ring */}
      <View
        style={[
          styles.ring,
          {
            width: size,
            height: size,
            borderRadius: size / 2,
            borderColor: batteryColor,
            borderWidth: 3,
            overflow: "hidden",
          },
        ]}
      >
        {/* Fill from bottom */}
        <Animated.View
          style={[
            styles.fill,
            {
              height: fillHeight,
              backgroundColor: batteryColor,
              opacity: 0.18,
            },
          ]}
        />
        {/* Glow overlay */}
        {isCharging && (
          <View
            style={[
              styles.fill,
              {
                height: `${level}%`,
                backgroundColor: batteryColor,
                opacity: 0.06,
              },
            ]}
          />
        )}
      </View>
      {/* Center text */}
      <View style={StyleSheet.absoluteFillObject} pointerEvents="none">
        <View style={styles.centerContent}>
          <Text style={[styles.percentage, { color: batteryColor }]}>
            {level}%
          </Text>
          <Text style={[styles.stateLabel, { color: colors.mutedForeground }]}>
            {stateLabel}
          </Text>
        </View>
      </View>
    </Animated.View>
  );
}

const styles = StyleSheet.create({
  wrapper: {
    justifyContent: "center",
    alignItems: "center",
  },
  ring: {
    position: "absolute",
    justifyContent: "flex-end",
  },
  fill: {
    position: "absolute",
    bottom: 0,
    left: 0,
    right: 0,
  },
  centerContent: {
    flex: 1,
    justifyContent: "center",
    alignItems: "center",
  },
  percentage: {
    fontSize: 52,
    fontFamily: "Inter_700Bold",
    letterSpacing: -2,
  },
  stateLabel: {
    fontSize: 14,
    fontFamily: "Inter_500Medium",
    marginTop: 2,
    textTransform: "uppercase",
    letterSpacing: 1,
  },
});
