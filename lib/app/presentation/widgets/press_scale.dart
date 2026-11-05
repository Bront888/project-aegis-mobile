import 'package:flutter/material.dart';

/// Shrinks [child] slightly while a finger is on it, so taps feel physical.
///
/// It only watches the pointer, so the child's own tap handling (an InkWell,
/// a button) works exactly as before. Nothing moves when the device asks to
/// reduce animations.
class PressScale extends StatefulWidget {
  const PressScale({required this.child, this.scale = 0.97, super.key});

  final Widget child;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;

    return Listener(
      // Translucent: react to a press anywhere on the child, even parts that
      // do not hit-test themselves, without stopping the child's own taps.
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
