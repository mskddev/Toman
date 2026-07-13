import 'dart:ui';
import 'package:flutter/material.dart';

void showGlassySnackBar(BuildContext context, String message) {
  final scaffoldMessenger = ScaffoldMessenger.of(context);
  scaffoldMessenger.hideCurrentSnackBar();

  final mediaQuery = MediaQuery.of(context);
  final screenHeight = mediaQuery.size.height;
  final statusBarHeight = mediaQuery.padding.top;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  final glassBgColor = isDark
      ? Colors.black.withValues(alpha: 0.55)
      : Colors.white.withValues(alpha: 0.75);
  final textColor = isDark ? Colors.white : Colors.black87;
  final borderColor = isDark
      ? Colors.white.withValues(alpha: 0.12)
      : Colors.black.withValues(alpha: 0.08);

  scaffoldMessenger.showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.only(
        bottom: screenHeight - statusBarHeight - 110,
        left: 20,
        right: 20,
      ),
      duration: const Duration(seconds: 3),
      content: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: glassBgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'PeydaFaNum',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: textColor,
                height: 1.4,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
