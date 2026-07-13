import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';

enum NotificationType { success, error, warning, info, loading }

class _ToastData {
  final UniqueKey key;
  final String message;
  final NotificationType type;

  _ToastData({
    required this.key,
    required this.message,
    required this.type,
  });
}

// Global list of currently active Toast data to ensure de-duplication
final List<_ToastData> _toastDataList = [];
OverlayEntry? _overlayEntry;
_ToastOverlayContainerState? _overlayState;

/// Displays a premium top-floating animated glassy toast notification.
/// Multiple active notifications will stack vertically in a Column without overlapping.
/// Returns a callback that can be used to manually dismiss the toast early.
VoidCallback showGlassyToast(
  BuildContext context,
  String message, {
  NotificationType type = NotificationType.info,
}) {
  // De-duplicate: If a Toast with the exact same message and type is already active,
  // simply refresh its timer and trigger a visual pulse instead of creating a new one.
  for (final toast in _toastDataList) {
    if (toast.message == message && toast.type == type) {
      _overlayState?.refreshToast(toast.key);
      return () => _overlayState?.removeToast(toast.key);
    }
  }

  final newToast = _ToastData(
    key: UniqueKey(),
    message: message,
    type: type,
  );

  _toastDataList.add(newToast);

  if (_overlayEntry == null) {
    final overlay = Overlay.of(context);
    _overlayEntry = OverlayEntry(
      builder: (context) => _ToastOverlayContainer(
        onEmpty: () {
          _overlayEntry?.remove();
          _overlayEntry = null;
          _overlayState = null;
        },
      ),
    );
    overlay.insert(_overlayEntry!);
  } else {
    _overlayState?.addToast(newToast);
  }
  
  return () => _overlayState?.removeToast(newToast.key);
}

class _ToastOverlayContainer extends StatefulWidget {
  final VoidCallback onEmpty;

  const _ToastOverlayContainer({required this.onEmpty});

  @override
  State<_ToastOverlayContainer> createState() => _ToastOverlayContainerState();
}

class _ToastOverlayContainerState extends State<_ToastOverlayContainer> {
  final List<_ToastData> _localToasts = List.from(_toastDataList);
  final Map<UniqueKey, GlobalKey<_ToastItemState>> _itemKeys = {};

  @override
  void initState() {
    super.initState();
    _overlayState = this;
  }

  void addToast(_ToastData toast) {
    setState(() {
      _localToasts.add(toast);
    });
  }

  void removeToast(UniqueKey key) {
    setState(() {
      _localToasts.removeWhere((t) => t.key == key);
      _toastDataList.removeWhere((t) => t.key == key);
      _itemKeys.remove(key);
    });
    if (_localToasts.isEmpty) {
      widget.onEmpty();
    }
  }

  void refreshToast(UniqueKey key) {
    final itemKey = _itemKeys[key];
    if (itemKey != null && itemKey.currentState != null) {
      itemKey.currentState!.refreshTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final statusBarHeight = mediaQuery.padding.top;

    return Positioned(
      top: statusBarHeight + 12,
      left: 20,
      right: 20,
      child: Material(
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _localToasts.map((toast) {
            final key = _itemKeys.putIfAbsent(
              toast.key,
              () => GlobalKey<_ToastItemState>(),
            );
            return Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: _ToastItem(
                key: key,
                data: toast,
                onDismissed: () => removeToast(toast.key),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _ToastItem extends StatefulWidget {
  final _ToastData data;
  final VoidCallback onDismissed;

  const _ToastItem({
    super.key,
    required this.data,
    required this.onDismissed,
  });

  @override
  State<_ToastItem> createState() => _ToastItemState();
}

class _ToastItemState extends State<_ToastItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  late Animation<double> _fadeAnimation;
  Timer? _dismissTimer;
  bool _isDismissing = false;

  late Key _horizontalDismissKey;
  late Key _upDismissKey;

  @override
  void initState() {
    super.initState();
    _horizontalDismissKey = UniqueKey();
    _upDismissKey = UniqueKey();

    _controller = AnimationController(
      duration: const Duration(milliseconds: 400),
      reverseDuration: const Duration(milliseconds: 250),
      vsync: this,
    );

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack, // Bouncy entry animation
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
    _startDismissTimer();
  }

  void _startDismissTimer() {
    if (widget.data.type == NotificationType.loading) return; // Loading toasts don't auto-dismiss
    _dismissTimer?.cancel();
    _dismissTimer = Timer(const Duration(milliseconds: 3200), () {
      if (mounted && !_isDismissing) {
        _dismiss();
      }
    });
  }

  void refreshTimer() {
    if (_isDismissing) return;
    _startDismissTimer();

    // Premium visual feedback: trigger a subtle pulse/nudge when refreshed
    if (_controller.isCompleted) {
      _controller.animateTo(0.85, duration: const Duration(milliseconds: 80))
          .then((_) => _controller.forward());
    }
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
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Determine colors and icons based on notification type
    Color statusColor;
    IconData statusIcon;
    Color glassBgColor;
    Color textColor;

    switch (widget.data.type) {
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
        textColor = isDark ? Colors.white : const Color(0xFFB45309); // Dark Amber Text
        break;
      case NotificationType.info:
        statusColor = const Color(0xFF51A2FF); // Clean Blue
        statusIcon = Icons.info_outline;
        glassBgColor = isDark
            ? const Color(0xFF082F49).withValues(alpha: 0.94) // Deep Dark Blue-950
            : const Color(0xFFF0F9FF).withValues(alpha: 0.96); // Frosted Light Blue-50
        textColor = isDark ? Colors.white : const Color(0xFF0369A1); // Dark Blue Text
        break;
      case NotificationType.loading:
        statusColor = const Color(0xFF51A2FF); // Clean Blue
        statusIcon = Icons.sync; // Not used directly, but needs a value
        glassBgColor = isDark
            ? const Color(0xFF082F49).withValues(alpha: 0.94) // Deep Dark Blue-950
            : const Color(0xFFF0F9FF).withValues(alpha: 0.96); // Frosted Light Blue-50
        textColor = isDark ? Colors.white : const Color(0xFF0369A1); // Dark Blue Text
        break;
    }

    final borderColor = statusColor.withValues(alpha: 0.35);

    return SlideTransition(
      position: _offsetAnimation,
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: Dismissible(
          key: _horizontalDismissKey,
          direction: DismissDirection.horizontal,
          onDismissed: (_) {
            dismissImmediately();
          },
          child: Dismissible(
            key: _upDismissKey,
            direction: DismissDirection.up,
            onDismissed: (_) {
              dismissImmediately();
            },
            child: GestureDetector(
              onTap: _dismiss, // Dismiss on tap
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
                        if (widget.data.type == NotificationType.loading)
                          SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                            ),
                          )
                        else
                          Icon(statusIcon, color: statusColor, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            widget.data.message,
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
