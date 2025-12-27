import 'package:flutter/material.dart';

/// Color constants for the Deadspot app
/// Based on the dark theme specification
class AppColors {
  AppColors._();

  // Primary Colors
  static const Color background = Color(0xFF0F172A);
  static const Color surface = Color(0xFF1E293B);
  static const Color surfaceLight = Color(0xFF334155);
  static const Color primary = Color(0xFF3B82F6);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color primaryDark = Color(0xFF2563EB);

  // Status Colors
  static const Color success = Color(0xFF22C55E);
  static const Color successLight = Color(0xFF4ADE80);
  static const Color successDark = Color(0xFF16A34A);

  static const Color warning = Color(0xFFEAB308);
  static const Color warningLight = Color(0xFFFACC15);
  static const Color warningDark = Color(0xFFCA8A04);

  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFF87171);
  static const Color errorDark = Color(0xFFDC2626);

  // Text Colors
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textTertiary = Color(0xFF64748B);
  static const Color textDisabled = Color(0xFF475569);

  // Border Colors
  static const Color border = Color(0xFF334155);
  static const Color borderLight = Color(0xFF475569);
  static const Color borderDark = Color(0xFF1E293B);

  // Signal Quality Colors (for network status visualization)
  static const Color signalExcellent = Color(0xFF22C55E);
  static const Color signalGood = Color(0xFF84CC16);
  static const Color signalFair = Color(0xFFEAB308);
  static const Color signalPoor = Color(0xFFF97316);
  static const Color signalDead = Color(0xFFEF4444);

  // Gradient Colors
  static const List<Color> primaryGradient = [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
  ];

  static const List<Color> successGradient = [
    Color(0xFF22C55E),
    Color(0xFF10B981),
  ];

  static const List<Color> backgroundGradient = [
    Color(0xFF0F172A),
    Color(0xFF1E293B),
  ];

  // Map Colors
  static const Color mapDeadzone = Color(0xFFEF4444);
  static const Color mapWeakzone = Color(0xFFF97316);
  static const Color mapGoodzone = Color(0xFF22C55E);
  static const Color mapUserLocation = Color(0xFF3B82F6);

  // Overlay Colors
  static const Color overlay = Color(0x80000000);
  static const Color overlayLight = Color(0x40000000);
  static const Color overlayDark = Color(0xCC000000);

  // Card Colors
  static const Color cardBackground = Color(0xFF1E293B);
  static const Color cardBackgroundElevated = Color(0xFF273548);

  /// Get color for signal quality (0-100 scale)
  static Color getSignalColor(int quality) {
    if (quality >= 80) return signalExcellent;
    if (quality >= 60) return signalGood;
    if (quality >= 40) return signalFair;
    if (quality >= 20) return signalPoor;
    return signalDead;
  }

  /// Get color for download speed (Mbps)
  static Color getSpeedColor(double speedMbps) {
    if (speedMbps >= 50) return signalExcellent;
    if (speedMbps >= 25) return signalGood;
    if (speedMbps >= 10) return signalFair;
    if (speedMbps >= 1) return signalPoor;
    return signalDead;
  }

  /// Get color for latency (ms)
  static Color getLatencyColor(int latencyMs) {
    if (latencyMs <= 20) return signalExcellent;
    if (latencyMs <= 50) return signalGood;
    if (latencyMs <= 100) return signalFair;
    if (latencyMs <= 200) return signalPoor;
    return signalDead;
  }
}
