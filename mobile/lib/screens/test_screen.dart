import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/speed_gauge.dart';

/// Speed test phases
enum TestPhase {
  idle,
  connecting,
  ping,
  download,
  upload,
  completed,
}

/// Speed test execution screen with animated gauge and phase progression
class TestScreen extends StatefulWidget {
  const TestScreen({super.key});

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen>
    with TickerProviderStateMixin {
  TestPhase _currentPhase = TestPhase.idle;
  double _currentSpeed = 0.0;
  double _downloadSpeed = 0.0;
  double _uploadSpeed = 0.0;
  int _ping = 0;
  double _progress = 0.0;
  bool _isTestRunning = false;
  bool _showCelebration = false;

  late AnimationController _celebrationController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  Timer? _simulationTimer;

  @override
  void initState() {
    super.initState();
    _celebrationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    _celebrationController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _startTest() {
    if (_isTestRunning) return;

    setState(() {
      _isTestRunning = true;
      _currentPhase = TestPhase.connecting;
      _currentSpeed = 0.0;
      _downloadSpeed = 0.0;
      _uploadSpeed = 0.0;
      _ping = 0;
      _progress = 0.0;
      _showCelebration = false;
    });

    HapticFeedback.mediumImpact();

    // Simulate test phases
    _runTestSimulation();
  }

  void _runTestSimulation() async {
    // Connecting phase
    await Future.delayed(const Duration(milliseconds: 1500));
    if (!mounted) return;
    setState(() => _currentPhase = TestPhase.ping);

    // Ping phase
    for (int i = 0; i < 5; i++) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      setState(() => _ping = 10 + math.Random().nextInt(30));
    }

    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() {
      _currentPhase = TestPhase.download;
      _progress = 0.0;
    });

    // Download phase
    final random = math.Random();
    final targetDownload = 50.0 + random.nextDouble() * 100;
    for (int i = 0; i <= 100; i += 2) {
      await Future.delayed(const Duration(milliseconds: 80));
      if (!mounted) return;
      setState(() {
        _progress = i / 100;
        _currentSpeed = (targetDownload * (i / 100)) +
            (random.nextDouble() * 10 - 5);
        _currentSpeed = _currentSpeed.clamp(0, 200);
      });
    }
    setState(() {
      _downloadSpeed = targetDownload;
      _currentPhase = TestPhase.upload;
      _progress = 0.0;
    });

    // Upload phase
    final targetUpload = 20.0 + random.nextDouble() * 50;
    for (int i = 0; i <= 100; i += 2) {
      await Future.delayed(const Duration(milliseconds: 80));
      if (!mounted) return;
      setState(() {
        _progress = i / 100;
        _currentSpeed = (targetUpload * (i / 100)) +
            (random.nextDouble() * 5 - 2.5);
        _currentSpeed = _currentSpeed.clamp(0, 200);
      });
    }
    setState(() {
      _uploadSpeed = targetUpload;
      _currentPhase = TestPhase.completed;
      _isTestRunning = false;
      _showCelebration = true;
    });

    _celebrationController.forward(from: 0);
    HapticFeedback.heavyImpact();
  }

  void _stopTest() {
    _simulationTimer?.cancel();
    setState(() {
      _isTestRunning = false;
      _currentPhase = TestPhase.idle;
      _currentSpeed = 0.0;
    });
  }

  String _getPhaseLabel() {
    switch (_currentPhase) {
      case TestPhase.idle:
        return 'Ready to test';
      case TestPhase.connecting:
        return 'Connecting...';
      case TestPhase.ping:
        return 'Testing Latency';
      case TestPhase.download:
        return 'Download';
      case TestPhase.upload:
        return 'Upload';
      case TestPhase.completed:
        return 'Complete!';
    }
  }

  int _getQualityScore() {
    // Simple quality score calculation
    double score = 0;
    if (_downloadSpeed >= 50) score += 40;
    else if (_downloadSpeed >= 25) score += 30;
    else if (_downloadSpeed >= 10) score += 20;
    else score += 10;

    if (_uploadSpeed >= 25) score += 30;
    else if (_uploadSpeed >= 10) score += 20;
    else score += 10;

    if (_ping <= 20) score += 30;
    else if (_ping <= 50) score += 20;
    else score += 10;

    return score.round();
  }

  String _getQualityLabel() {
    final score = _getQualityScore();
    if (score >= 80) return 'Excellent';
    if (score >= 60) return 'Good';
    if (score >= 40) return 'Fair';
    if (score >= 20) return 'Poor';
    return 'Dead Spot';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Speed Test'),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            if (_isTestRunning) {
              _showStopTestDialog();
            } else {
              Navigator.pop(context);
            }
          },
        ),
        actions: [
          if (_currentPhase == TestPhase.completed)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareResult,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    // Speed Gauge
                    _buildSpeedGauge(),
                    const SizedBox(height: 32),
                    // Phase indicator
                    _buildPhaseIndicator(),
                    const SizedBox(height: 32),
                    // Results or Progress
                    if (_currentPhase == TestPhase.completed)
                      _buildResultsSummary()
                    else if (_isTestRunning)
                      _buildProgressInfo(),
                  ],
                ),
              ),
            ),
            // Bottom button area
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedGauge() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Celebration particles
        if (_showCelebration) _buildCelebrationParticles(),
        // Main gauge
        SpeedGauge(
          currentSpeed: _currentSpeed,
          maxSpeed: 200,
          label: _getPhaseLabel(),
          isAnimating: _isTestRunning,
          size: 280,
        ),
      ],
    );
  }

  Widget _buildCelebrationParticles() {
    return AnimatedBuilder(
      animation: _celebrationController,
      builder: (context, child) {
        return CustomPaint(
          size: const Size(300, 300),
          painter: _CelebrationPainter(
            progress: _celebrationController.value,
            color: AppColors.getSignalColor(_getQualityScore()),
          ),
        );
      },
    );
  }

  Widget _buildPhaseIndicator() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildPhaseStep(
            icon: Icons.network_ping,
            label: 'Ping',
            isActive: _currentPhase == TestPhase.ping,
            isCompleted: _currentPhase.index > TestPhase.ping.index,
            value: _ping > 0 ? '$_ping ms' : '--',
          ),
          _buildPhaseDivider(
            isCompleted: _currentPhase.index > TestPhase.ping.index,
          ),
          _buildPhaseStep(
            icon: Icons.download,
            label: 'Download',
            isActive: _currentPhase == TestPhase.download,
            isCompleted: _currentPhase.index > TestPhase.download.index,
            value: _downloadSpeed > 0
                ? '${_downloadSpeed.toStringAsFixed(1)}'
                : '--',
            unit: 'Mbps',
          ),
          _buildPhaseDivider(
            isCompleted: _currentPhase.index > TestPhase.download.index,
          ),
          _buildPhaseStep(
            icon: Icons.upload,
            label: 'Upload',
            isActive: _currentPhase == TestPhase.upload,
            isCompleted: _currentPhase.index > TestPhase.upload.index,
            value: _uploadSpeed > 0
                ? '${_uploadSpeed.toStringAsFixed(1)}'
                : '--',
            unit: 'Mbps',
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseStep({
    required IconData icon,
    required String label,
    required bool isActive,
    required bool isCompleted,
    required String value,
    String? unit,
  }) {
    final color = isCompleted
        ? AppColors.success
        : (isActive ? AppColors.primary : AppColors.textTertiary);

    return Expanded(
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              shape: BoxShape.circle,
              border: isActive
                  ? Border.all(color: color, width: 2)
                  : null,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.titleSmall.copyWith(
              color: isCompleted || isActive
                  ? AppColors.textPrimary
                  : AppColors.textTertiary,
            ),
          ),
          if (unit != null)
            Text(
              unit,
              style: AppTextStyles.caption,
            ),
          Text(
            label,
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildPhaseDivider({required bool isCompleted}) {
    return Container(
      width: 30,
      height: 2,
      color: isCompleted ? AppColors.success : AppColors.border,
    );
  }

  Widget _buildProgressInfo() {
    if (_currentPhase == TestPhase.connecting) {
      return Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Finding optimal server...',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      );
    }

    if (_currentPhase == TestPhase.download ||
        _currentPhase == TestPhase.upload) {
      return Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: _progress,
              backgroundColor: AppColors.surface,
              valueColor: AlwaysStoppedAnimation<Color>(
                _currentPhase == TestPhase.download
                    ? AppColors.success
                    : AppColors.primary,
              ),
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${(_progress * 100).toInt()}%',
            style: AppTextStyles.labelMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildResultsSummary() {
    final qualityScore = _getQualityScore();
    final qualityColor = AppColors.getSignalColor(qualityScore);

    return Column(
      children: [
        // Quality score badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                qualityColor.withOpacity(0.2),
                qualityColor.withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: qualityColor.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getQualityIcon(qualityScore),
                color: qualityColor,
                size: 32,
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _getQualityLabel(),
                    style: AppTextStyles.titleLarge.copyWith(
                      color: qualityColor,
                    ),
                  ),
                  Text(
                    'Quality Score: $qualityScore',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        // Detailed results
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              _buildResultRow(
                icon: Icons.download,
                label: 'Download',
                value: '${_downloadSpeed.toStringAsFixed(1)} Mbps',
                color: AppColors.getSpeedColor(_downloadSpeed),
              ),
              const Divider(height: 24, color: AppColors.border),
              _buildResultRow(
                icon: Icons.upload,
                label: 'Upload',
                value: '${_uploadSpeed.toStringAsFixed(1)} Mbps',
                color: AppColors.getSpeedColor(_uploadSpeed),
              ),
              const Divider(height: 24, color: AppColors.border),
              _buildResultRow(
                icon: Icons.speed,
                label: 'Latency',
                value: '$_ping ms',
                color: AppColors.getLatencyColor(_ping),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 16),
        Text(label, style: AppTextStyles.bodyMedium),
        const Spacer(),
        Text(
          value,
          style: AppTextStyles.titleMedium.copyWith(color: color),
        ),
      ],
    );
  }

  IconData _getQualityIcon(int score) {
    if (score >= 80) return Icons.sentiment_very_satisfied;
    if (score >= 60) return Icons.sentiment_satisfied;
    if (score >= 40) return Icons.sentiment_neutral;
    if (score >= 20) return Icons.sentiment_dissatisfied;
    return Icons.sentiment_very_dissatisfied;
  }

  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border),
        ),
      ),
      child: SafeArea(
        child: _currentPhase == TestPhase.completed
            ? Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.home),
                      label: const Text('Done'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _startTest,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Test Again'),
                    ),
                  ),
                ],
              )
            : AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, child) {
                  if (!_isTestRunning) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: child,
                    );
                  }
                  return child!;
                },
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isTestRunning ? _stopTest : _startTest,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isTestRunning
                          ? AppColors.error
                          : AppColors.primary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _isTestRunning ? Icons.stop : Icons.play_arrow,
                          size: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isTestRunning ? 'Stop Test' : 'Start Test',
                          style: AppTextStyles.buttonLarge,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  void _showStopTestDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Stop Test?'),
        content: const Text(
          'The test is still in progress. Are you sure you want to stop?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _stopTest();
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
            ),
            child: const Text('Stop'),
          ),
        ],
      ),
    );
  }

  void _shareResult() {
    // Implement share functionality
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Download: ${_downloadSpeed.toStringAsFixed(1)} Mbps | '
          'Upload: ${_uploadSpeed.toStringAsFixed(1)} Mbps | '
          'Ping: $_ping ms',
        ),
        action: SnackBarAction(
          label: 'Copy',
          onPressed: () {
            Clipboard.setData(ClipboardData(
              text: 'Deadspot Speed Test Results:\n'
                  'Download: ${_downloadSpeed.toStringAsFixed(1)} Mbps\n'
                  'Upload: ${_uploadSpeed.toStringAsFixed(1)} Mbps\n'
                  'Ping: $_ping ms',
            ));
          },
        ),
      ),
    );
  }
}

/// Custom painter for celebration particles
class _CelebrationPainter extends CustomPainter {
  final double progress;
  final Color color;

  _CelebrationPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final random = math.Random(42); // Fixed seed for consistent animation

    for (int i = 0; i < 20; i++) {
      final angle = (i / 20) * 2 * math.pi;
      final distance = 50 + progress * 100 * (0.8 + random.nextDouble() * 0.4);
      final particleSize = 4 * (1 - progress);

      final offset = Offset(
        center.dx + distance * math.cos(angle),
        center.dy + distance * math.sin(angle),
      );

      final paint = Paint()
        ..color = color.withOpacity((1 - progress) * 0.8)
        ..style = PaintingStyle.fill;

      canvas.drawCircle(offset, particleSize, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}
