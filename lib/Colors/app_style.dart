import 'dart:ui';

import 'package:flutter/material.dart';

// ================= 全局样式定义 =================
class AppStyle {
  static const Color primaryBlue = Color(0xFF0066CC);
  static const Color secondaryBlue = Color(0xFFE6F0FA);
  static const Color bg = Color(0xFFF2F4F7);
  static const Color textMain = Color(0xFF1A202C);
  static const Color textSub = Color(0xFF718096);
  static const Color cardWhite = Colors.white;

  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);

  static BoxDecoration cardDecoration = BoxDecoration(
    color: cardWhite,
    borderRadius: BorderRadius.circular(16),
    boxShadow: [
      BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
    ],
    border: Border.all(color: Colors.grey.withOpacity(0.1)),
  );
}
