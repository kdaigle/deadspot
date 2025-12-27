import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Animated circular gauge that displays speed during a network test
/// Color changes based on the current speed quality
class SpeedGauge extends StatefulWidget {
  /// Current speed value to display (in Mbps)
  final double currentSpeed;

  /// Maximum speed for the gauge scale
  final double maxSpeed;

  /// Label to show below the speed value (e.g., "Download", "Upload")
  final String label;

  /// Whether the gauge is currently animating/testing
  final bool isAnimating;

  /// Size of the gauge widget
  final double size;

  const SpeedGauge({
    super.key,
    required this.currentSpeed,
    this.maxSpeed = 100,
    this.label = '',
    this.isAnimating = false,
    this.size = 250,
  });

  @override
  State<SpeedGauge> createState() => _SpeedGaugeState();
}

class _SpeedGaugeState extends State<SpeedGauge>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.1).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    if (widget.isAnimating) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(SpeedGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isAnimating && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isAnimating && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Color _getSpeedColor() {
    return AppColors.getSpeedColor(widget.currentSpeed);
  }

  String _formatSpeed(double speed) {
    if (speed >= 1000) {
      return (speed / 1000).toStringAsFixed(1);
    }
    if (speed >= 100) {
      return speed.toStringAsFixed(0);
    }
    if (speed >= 10) {
      return speed.toStringAsFixed(1);
    }
    return speed.toStringAsFixed(2);
  }

  String _getSpeedUnit(double speed) {
    if (speed >= 1000) {
      return 'Gbps';
    }
    return 'Mbps';
  }

  @override
  Widget build(BuildContext context) {
    final speedColor = _getSpeedColor();

    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        final scale = widget.isAnimating ? _pulseAnimation.value : 1.0;
        return Transform.scale(
          scale: scale,
          child: SizedBox(
            width: widget.size,
            height: widget.size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background circle with gradient
                CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _GaugeBackgroundPainter(),
                ),
                // Progress arc
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    begin: 0,
                    end: (widget.currentSpeed / widget.maxSpeed).clamp(0.0, 1.0),
                  ),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutCubic,
                  builder: (context, progress, _) {
                    return CustomPaint(
                      size: Size(widget.size, widget.size),
                      painter: _GaugeProgressPainter(
                        progress: progress,
                        color: speedColor,
                        isAnimating: widget.isAnimating,
                      ),
                    );
                  },
                ),
                // Speed value display
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: widget.currentSpeed),
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) {
                        return Text(
                          _formatSpeed(value),
                          style: AppTextStyles.speedValue.copyWith(
                            color: speedColor,
                            fontSize: widget.size * 0.18,
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getSpeedUnit(widget.currentSpeed),
                      style: AppTextStyles.speedUnit.copyWith(
                        fontSize: widget.size * 0.07,
                      ),
                    ),
                    if (widget.label.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: speedColor.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          widget.label,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: speedColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                // Tick marks
                CustomPaint(
                  size: Size(widget.size, widget.size),
                  painter: _GaugeTicksPainter(maxSpeed: widget.maxSpeed),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GaugeBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    const startAngle = 135 * (math.pi / 180);
    const sweepAngle = 270 * (math.pi / 180);

    // Background arc
    final bgPaint = Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.06
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Inner glow
    final glowPaint = Paint()
      ..color = AppColors.surfaceLight.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.02
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - size.width * 0.04),
      startAngle,
      sweepAngle,
      false,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GaugeProgressPainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool isAnimating;

  _GaugeProgressPainter({
    required this.progress,
    required this.color,
    required this.isAnimating,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.42;
    const startAngle = 135 * (math.pi / 180);
    final sweepAngle = 270 * (math.pi / 180) * progress;

    // Gradient progress arc
    final progressPaint = Paint()
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + 270 * (math.pi / 180),
        colors: [
          color.withOpacity(0.5),
          color,
        ],
        transform: GradientRotation(startAngle),
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.06
      ..strokeCap = StrokeCap.round;

    if (progress > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        progressPaint,
      );

      // Glow effect
      final glowPaint = Paint()
        ..color = color.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.12
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        false,
        glowPaint,
      );
    }

    // End cap indicator
    if (progress > 0.01) {
      final endAngle = startAngle + sweepAngle;
      final endPoint = Offset(
        center.dx + radius * math.cos(endAngle),
        center.dy + radius * math.sin(endAngle),
      );

      final capPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      canvas.drawCircle(endPoint, size.width * 0.035, capPaint);

      // Cap glow
      final capGlowPaint = Paint()
        ..color = color.withOpacity(0.5)
        ..style = PaintingStyle.fill
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      canvas.drawCircle(endPoint, size.width * 0.04, capGlowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugeProgressPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.isAnimating != isAnimating;
  }
}

class _GaugeTicksPainter extends CustomPainter {
  final double maxSpeed;

  _GaugeTicksPainter({required this.maxSpeed});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.35;
    const startAngle = 135 * (math.pi / 180);
    const totalAngle = 270 * (math.pi / 180);

    final tickPaint = Paint()
      ..color = AppColors.textTertiary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final majorTickPaint = Paint()
      ..color = AppColors.textSecondary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Draw tick marks
    const numTicks = 10;
    for (int i = 0; i <= numTicks; i++) {
      final angle = startAngle + (totalAngle * i / numTicks);
      final isMajor = i % 2 == 0;
      final innerRadius = radius - (isMajor ? 10 : 6);
      final outerRadius = radius;

      final startPoint = Offset(
        center.dx + innerRadius * math.cos(angle),
        center.dy + innerRadius * math.sin(angle),
      );
      final endPoint = Offset(
        center.dx + outerRadius * math.cos(angle),
        center.dy + outerRadius * math.sin(angle),
      );

      canvas.drawLine(startPoint, endPoint, isMajor ? majorTickPaint : tickPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugeTicksPainter oldDelegate) {
    return oldDelegate.maxSpeed != maxSpeed;
  }
}
