import 'package:flutter/material.dart';

/// Shared controller for the collapsing bottom navigation bar and FAB.
class NavVisibilityController {
  NavVisibilityController._();
  static final ValueNotifier<bool> navVisible = ValueNotifier<bool>(true);

  static void show() {
    if (!navVisible.value) {
      navVisible.value = true;
    }
  }
}

/// Wraps a tab's scrollable so vertical scrolling collapses/reveals the
/// shared bottom navigation bar using YouTube-style travel thresholds.
class CollapsingNavScrollListener extends StatefulWidget {
  final Widget child;

  const CollapsingNavScrollListener({super.key, required this.child});

  @override
  State<CollapsingNavScrollListener> createState() =>
      _CollapsingNavScrollListenerState();
}

class _CollapsingNavScrollListenerState
    extends State<CollapsingNavScrollListener> {
  double _downTravel = 0.0;
  double _upTravel = 0.0;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollUpdateNotification>(
      onNotification: (notification) {
        if (notification.depth != 0) return false;
        if (notification.metrics.axis != Axis.vertical) return false;

        final pixels = notification.metrics.pixels;
        final delta = notification.scrollDelta ?? 0.0;

        if (pixels <= 12) {
          _downTravel = 0.0;
          _upTravel = 0.0;
          if (!NavVisibilityController.navVisible.value) {
            NavVisibilityController.navVisible.value = true;
          }
          return false;
        }

        if (delta > 0) {
          _upTravel = 0.0;
          _downTravel += delta;
          if (_downTravel >= 24 && pixels > 72) {
            if (NavVisibilityController.navVisible.value) {
              NavVisibilityController.navVisible.value = false;
            }
          }
        } else if (delta < 0) {
          _downTravel = 0.0;
          _upTravel += -delta;
          if (_upTravel >= 16) {
            if (!NavVisibilityController.navVisible.value) {
              NavVisibilityController.navVisible.value = true;
            }
          }
        }
        return false;
      },
      child: widget.child,
    );
  }
}
