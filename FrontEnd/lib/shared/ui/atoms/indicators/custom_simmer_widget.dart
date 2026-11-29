import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:dbnus/shared/constants/color_const.dart';

/// A customizable shimmer widget driven by a [Timer] and an animated [LinearGradient].
///
/// Wraps [child] with a sweeping [ShaderMask] when provided, or renders a
/// standalone placeholder box sized by [width] and [height].
class CustomSimmerWidget extends StatefulWidget {
  const CustomSimmerWidget({
    super.key,
    this.child,
    this.gradient,
    this.duration = const Duration(milliseconds: 1400),
    this.tickInterval = const Duration(milliseconds: 16),
    this.autoStopDuration,
    this.onTimerComplete,
    this.enabled = true,
    this.width,
    this.height,
    this.borderRadius = BorderRadius.zero,
  });

  final Widget? child;
  final LinearGradient? gradient;
  final Duration duration;
  final Duration tickInterval;
  final Duration? autoStopDuration;
  final VoidCallback? onTimerComplete;
  final bool enabled;
  final double? width;
  final double? height;
  final BorderRadiusGeometry borderRadius;

  @override
  State<CustomSimmerWidget> createState() => _CustomSimmerWidgetState();
}

class _CustomSimmerWidgetState extends State<CustomSimmerWidget> {
  static const LinearGradient _defaultGradient = LinearGradient(
    colors: [
      ColorConst.lineGrey,
      ColorConst.scaffoldBg,
      ColorConst.lineGrey,
    ],
    stops: [0.1, 0.5, 0.9],
    begin: Alignment(-1.0, -0.3),
    end: Alignment(1.0, 0.3),
    tileMode: TileMode.clamp,
  );

  Timer? _sweepTimer;
  Timer? _stopTimer;
  final ValueNotifier<double> _progress = ValueNotifier<double>(0.0);
  late bool _isActive;

  @override
  void initState() {
    super.initState();
    _isActive = widget.enabled;
    if (_isActive) {
      _startTimers();
    }
  }

  @override
  void didUpdateWidget(covariant CustomSimmerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled ||
        widget.duration != oldWidget.duration ||
        widget.tickInterval != oldWidget.tickInterval ||
        widget.autoStopDuration != oldWidget.autoStopDuration) {
      _isActive = widget.enabled;
      if (_isActive) {
        _startTimers();
      } else {
        _stopTimers();
      }
    }
  }

  void _startTimers() {
    _stopTimers();
    final totalMs = widget.duration.inMilliseconds.clamp(1, 600000);
    final tickMs = widget.tickInterval.inMilliseconds.clamp(1, totalMs);
    final step = tickMs / totalMs;

    _sweepTimer = Timer.periodic(widget.tickInterval, (_) {
      if (!mounted) return;
      final next = _progress.value + step;
      _progress.value = next >= 1.0 ? next - 1.0 : next;
    });

    if (widget.autoStopDuration != null) {
      _stopTimer = Timer(widget.autoStopDuration!, () {
        if (!mounted) return;
        _stopTimers();
        setState(() => _isActive = false);
        widget.onTimerComplete?.call();
      });
    }
  }

  void _stopTimers() {
    _sweepTimer?.cancel();
    _sweepTimer = null;
    _stopTimer?.cancel();
    _stopTimer = null;
  }

  @override
  void dispose() {
    _stopTimers();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isActive) {
      return widget.child ??
          Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              color: ColorConst.lineGrey,
              borderRadius: widget.borderRadius,
            ),
          );
    }

    final baseGradient = widget.gradient ?? _defaultGradient;

    return ValueListenableBuilder<double>(
      valueListenable: _progress,
      builder: (context, value, child) {
        final activeGradient = LinearGradient(
          colors: baseGradient.colors,
          stops: baseGradient.stops,
          begin: baseGradient.begin,
          end: baseGradient.end,
          tileMode: baseGradient.tileMode,
          transform: _SlidingGradientTransform(
            slidePercent: -1.0 + (value * 3.0),
          ),
        );

        if (child != null) {
          return ShaderMask(
            blendMode: BlendMode.srcATop,
            shaderCallback: (bounds) => activeGradient.createShader(bounds),
            child: child,
          );
        }

        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: widget.borderRadius,
            gradient: activeGradient,
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform({required this.slidePercent});

  final double slidePercent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}
