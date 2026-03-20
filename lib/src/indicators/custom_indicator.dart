import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../smart_pull_to_refresh.dart';

class MyCustomIndicator extends StatefulWidget {
  final RefreshController controller;

  const MyCustomIndicator({super.key, required this.controller});

  @override
  State<MyCustomIndicator> createState() => _MyCustomIndicatorState();
}

class _MyCustomIndicatorState extends State<MyCustomIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _rotateController;

  @override
  void initState() {
    super.initState();
    _rotateController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    widget.controller.addListener(_onControllerChange);
  }

  void _onControllerChange() {
    if (widget.controller.isRefreshing) {
      if (!_rotateController.isAnimating) _rotateController.repeat();
    } else {
      _rotateController.stop();
    }
  }

  @override
  void dispose() {
    _rotateController.dispose();
    widget.controller.removeListener(_onControllerChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, _rotateController]),
      builder: (context, child) {
        final progress = widget.controller.progress;
        final isRefreshing = widget.controller.isRefreshing;

        return Center(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 31,
                      height: 31,
                      child: CircularProgressIndicator(
                        value: isRefreshing ? null : progress.clamp(0.0, 1.0),
                        strokeWidth: 3,
                        backgroundColor: Colors.white10,
                        valueColor: AlwaysStoppedAnimation(
                          progress >= 1.0 || isRefreshing
                              ? Colors.blueAccent
                              : Colors.white38,
                        ),
                      ),
                    ),
                    Transform.rotate(
                      angle: isRefreshing
                          ? _rotateController.value * 2 * math.pi
                          : 0,
                      child: Icon(
                        isRefreshing ? Icons.sync : Icons.arrow_downward,
                        size: 20,
                        color: progress >= 1.0 || isRefreshing
                            ? Colors.blueAccent
                            : Colors.white38,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isRefreshing
                      ? 'Updating...'
                      : progress >= 1.0
                      ? 'Release to refresh'
                      : 'Pull to refresh',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: progress >= 1.0 || isRefreshing
                        ? Colors.blueAccent
                        : Colors.white38,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
