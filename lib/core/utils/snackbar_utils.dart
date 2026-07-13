import 'dart:ui';
import 'package:flutter/material.dart';

enum NotificationType { success, error, warning, info }

OverlayEntry? _currentOverlayEntry;
_GlassyNotificationWidgetState? _currentState;

/// Displays a premium top-floating animated glassy toast notification.
/// This uses the Flutter [Overlay] system to achieve custom positioning
/// and animations (equivalent to a custom toast notification).
void showGlassyToast(
  BuildContext context,
  String message, {
  NotificationType type = NotificationType.info,
}) {
  final overlayState = Overlay.of(context);

  // If there's an active notification, dismiss it immediately to prevent overlapping
  if (_currentOverlayEntry != null) {
    _currentState?.dismissImmediately();
  }

  final stableKey = UniqueKey(); // Create stable key outside the builder callback

  late OverlayEntry overlayEntry;
  overlayEntry = OverlayEntry(
    builder: (context) => _GlassyNotificationWidget(
      key: stableKey,
      message: message,
      type: type,
      onDismissed: () {
        if (_currentOverlayEntry == overlayEntry) {
          _currentOverlayEntry = null;
          _currentState = null;
        }
        overlayEntry.remove();
      },
      onCreated: (state) {
        _currentState = state;
      },
    ),
  );

  _currentOverlayEntry = overlayEntry;
  overlayState.insert(overlayEntry);
}

class _GlassyNotificationWidget extends StatefulWidget {
  final String message;
  final NotificationType type;
  final VoidCallback onDismissed;
  final Function(_GlassyNotificationWidgetState) onCreated;

  const _GlassyNotificationWidget({
    super.key,
    required this.message,
    required this.type,
    required this.onDismissed,
    required this.onCreated,
  });

  @override
  State<_GlassyNotificationWidget> createState() => _GlassyNotificationWidgetState();
}

class _GlassyNotificationWidgetState extends State<_GlassyNotificationWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  late Animation<double> _fadeAnimation;
  bool _isDismissing = false;

  @override
  void initState() {
    super.initState();
    widget.onCreated(this);

    _controller = AnimationController(
      duration: const Duration(milliseconds: 350),
      reverseDuration: const Duration(milliseconds: 250),
      vsync: this,
    );

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut, // Smooth ease-out slide-in without bouncing
      reverseCurve: const Threshold(0.0), // Keeps in place during reverse so it only fades out
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
      reverseCurve: Curves.easeOut, // Fade out smoothly on reverse
    ));

    _controller.forward();

    // Auto dismiss after 3.2 seconds
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (mounted && !_isDismissing) {
        _dismiss();
      }
    });
  }

  void _dismiss() {
    if (_isDismissing) return;
    setState(() {
      _isDismissing = true;
    });
    _controller.reverse().then((_) {
      widget.onDismissed();
    });
  }

  void dismissImmediately() {
    if (_isDismissing) return;
    _isDismissing = true;
    widget.onDismissed();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final statusBarHeight = mediaQuery.padding.top;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Determine colors and icons based on notification type
    Color statusColor;
    IconData statusIcon;
    Color glassBgColor;
    Color textColor;
    
    switch (widget.type) {
      case NotificationType.success:
        statusColor = const Color(0xFF4CAF50); // Beautiful Green
        statusIcon = Icons.check_circle_outline;
        glassBgColor = isDark
            ? const Color(0xFF064E3B).withValues(alpha: 0.85) // Rich Dark Green
            : const Color(0xFFECFDF5).withValues(alpha: 0.96); // Frosted Light Emerald-50
        textColor = isDark ? Colors.white : const Color(0xFF047857); // Dark Green Text
        break;
      case NotificationType.error:
        statusColor = const Color(0xFFE53935); // Premium Red
        statusIcon = Icons.error_outline;
        glassBgColor = isDark
            ? const Color(0xFF7F1D1D).withValues(alpha: 0.85) // Rich Dark Red
            : const Color(0xFFFEF2F2).withValues(alpha: 0.96); // Frosted Light Red-50
        textColor = isDark ? Colors.white : const Color(0xFFB91C1C); // Dark Red Text
        break;
      case NotificationType.warning:
        statusColor = const Color(0xFFFF9800); // Amber/Orange
        statusIcon = Icons.warning_amber_outlined;
        glassBgColor = isDark
            ? const Color(0xFF78350F).withValues(alpha: 0.85) // Rich Dark Amber
            : const Color(0xFFFFFBEB).withValues(alpha: 0.96); // Frosted Light Amber-50
        textColor = isDark ? Colors.white : const Color(0xFFB45309); // Dark Orange Text
        break;
      case NotificationType.info:
        statusColor = Theme.of(context).colorScheme.primary;
        statusIcon = Icons.info_outline;
        glassBgColor = isDark
            ? const Color(0xFF0F172A).withValues(alpha: 0.94) // Slate-900
            : const Color(0xFFF1F5F9).withValues(alpha: 0.96); // Slate-100
        textColor = isDark ? Colors.white : const Color(0xFF1E293B); // Slate-800
        break;
    }

    final borderColor = statusColor.withValues(alpha: 0.35);

    return Positioned(
      top: statusBarHeight + 12,
      left: 20,
      right: 20,
      child: SlideTransition(
        position: _offsetAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: GestureDetector(
              onTap: _dismiss, // Dismiss instantly on tap
              child: ClipRRect(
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
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: statusColor.withValues(alpha: 0.08),
                          blurRadius: 16,
                          spreadRadius: 2,
                          offset: const Offset(0, 8),
                        ),
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, color: statusColor, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.message,
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl, // Correct RTL layout for Persian punctuation
                            style: TextStyle(
                              fontFamily: 'PeydaFaNum',
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
