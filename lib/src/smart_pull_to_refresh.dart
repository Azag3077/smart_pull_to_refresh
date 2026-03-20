import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'enums/enums.dart';
import 'indicators/indicators.dart';
import 'utils/constants.dart';

/// Controller to track the state and progress of the refresh indicator.
class RefreshController extends ChangeNotifier {
  RefreshState _state = RefreshState.idle;
  double _progress = 0.0;
  double _dragOffset = 0.0;

  RefreshState get state => _state;

  /// Pull progress from 0.0 to 1.0 (and beyond).
  double get progress => _progress;

  /// The current drag offset.
  double get dragOffset => _dragOffset;

  bool get isRefreshing => _state.isRefreshing;

  void _update(RefreshState state, double progress, double dragOffset) {
    final changed =
        _state != state || _progress != progress || _dragOffset != dragOffset;

    if (changed) {
      _state = state;
      _progress = progress;
      _dragOffset = dragOffset;
      notifyListeners();
    }
  }
}

typedef RefreshIndicatorBuilder =
    Widget Function(BuildContext context, RefreshController controller);

class SmartPullToRefresh extends StatefulWidget {
  const SmartPullToRefresh({
    super.key,
    required this.child,
    required this.onRefresh,
    this.indicatorType = .normal,
    this.triggerOffset = kTriggerOffset,
    this.indicatorHeight = kIndicatorHeight,
    this.maxPullDistance = kMaxPullDistance,
  });

  final Widget child;
  final RefreshCallback onRefresh;
  final IndicatorType indicatorType;
  final double triggerOffset;
  final double indicatorHeight;
  final double maxPullDistance;

  @override
  State<SmartPullToRefresh> createState() => _SmartPullToRefreshState();
}

class _SmartPullToRefreshState extends State<SmartPullToRefresh>
    with SingleTickerProviderStateMixin {
  final _refreshController = RefreshController();
  late final AnimationController _animationController;
  late final _RefreshScrollPhysics _physics;

  double _collapseStartOffset = 0.0;

  @override
  void initState() {
    super.initState();

    _physics = _RefreshScrollPhysics(controller: _refreshController);
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _animationController.addListener(_animationControllerListener);
  }

  @override
  void dispose() {
    _animationController.removeListener(_animationControllerListener);
    _animationController.dispose();
    _refreshController.dispose();
    super.dispose();
  }

  void _animationControllerListener() {
    if (_refreshController.state.isCollapsing) {
      _updateOffset(_collapseStartOffset * (1.0 - _animationController.value));
    }
  }

  void _updateOffset(double offset) {
    final dragOffset = offset.clamp(0.0, widget.maxPullDistance);

    // Only start progress AFTER the indicator is fully visible (dragOffset >= indicatorHeight)
    double progress = 0.0;
    if (dragOffset > widget.indicatorHeight) {
      final range = widget.triggerOffset - widget.indicatorHeight;
      progress = ((dragOffset - widget.indicatorHeight) / range).clamp(
        0.0,
        2.0,
      );
    }

    late final RefreshState newState;
    if (_refreshController.state.isRefreshing) {
      newState = .refreshing;
      progress = 1.0;
    } else if (_refreshController.state.isCollapsing) {
      newState = dragOffset > 1e-3 ? .collapsing : .idle;
    } else if (dragOffset > 0) {
      newState = dragOffset >= widget.triggerOffset ? .armed : .pulling;
    } else {
      newState = .idle;
    }

    _refreshController._update(newState, progress, dragOffset);
  }

  Future<void> _handleRefresh() async {
    _refreshController._update(.refreshing, 1.0, widget.triggerOffset);

    await widget.onRefresh();

    if (mounted) {
      _startCollapse();
    }
  }

  void _startCollapse() {
    _collapseStartOffset = _refreshController.dragOffset;
    _refreshController._update(
      .collapsing,
      _refreshController.progress,
      _refreshController.dragOffset,
    );
    _animationController.forward(from: 0.0).then((_) {
      if (mounted) _updateOffset(0.0);
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    final dragOffset = _refreshController.dragOffset;

    if (notification is ScrollUpdateNotification) {
      if (_refreshController.state.isRefreshing ||
          _refreshController.state.isCollapsing) {
        return false;
      }

      // Handle pull down
      if (notification.metrics.pixels <= 0 && notification.scrollDelta! < 0) {
        _updateOffset(dragOffset - notification.scrollDelta!);
        return true;
      }

      // Handle dragging back up when indicator is visible
      if (dragOffset > 0 && notification.scrollDelta! > 0) {
        final newOffset = math.max(0.0, dragOffset - notification.scrollDelta!);
        _updateOffset(newOffset);
        return true;
      }
    } else if (notification is OverscrollNotification) {
      if (_refreshController.state.isRefreshing ||
          _refreshController.state.isCollapsing) {
        return false;
      }

      if (notification.overscroll < 0) {
        _updateOffset(dragOffset - notification.overscroll);
        return true;
      } else if (notification.overscroll > 0 && dragOffset > 0) {
        _updateOffset(math.max(0.0, dragOffset - notification.overscroll));
        return true;
      }
    } else if (notification is ScrollEndNotification) {
      if (_refreshController.state.isArmed) {
        _handleRefresh();
      } else if (dragOffset > 0 && !_refreshController.state.isRefreshing) {
        _startCollapse();
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: ListenableBuilder(
        listenable: _refreshController,
        builder: (context, child) {
          final dragOffset = _refreshController.dragOffset;

          return Stack(
            children: <Widget>[
              ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  physics: _physics.applyTo(
                    ScrollConfiguration.of(context).getScrollPhysics(context),
                  ),
                ),
                child: child!,
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: dragOffset,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: .bottomCenter,
                    minHeight: 0,
                    maxHeight: widget.indicatorHeight,
                    child: Builder(
                      builder: (context) {
                        switch (widget.indicatorType) {
                          case .normal:
                            return MyCustomIndicator(
                              controller: _refreshController,
                            );
                        }
                      },
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _RefreshScrollPhysics extends ScrollPhysics {
  const _RefreshScrollPhysics({required this.controller, super.parent});

  final RefreshController controller;

  @override
  _RefreshScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return _RefreshScrollPhysics(
      controller: controller,
      parent: buildParent(ancestor),
    );
  }

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    // If the indicator is currently visible (dragOffset > 0),
    // we block the list from scrolling "down" (increasing pixels)
    // until the indicator is fully pushed back up.
    if (controller.dragOffset > 0 &&
        value > position.pixels &&
        position.pixels <= 0) {
      return value - position.pixels;
    }
    return super.applyBoundaryConditions(position, value);
  }
}
