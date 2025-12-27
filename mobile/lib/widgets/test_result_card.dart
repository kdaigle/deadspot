import 'package:flutter/material.dart';
import '../models/test_result.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Compact card widget displaying a speed test result
/// Shows download/upload/latency values with quality indicator
class TestResultCard extends StatelessWidget {
  /// The test result to display
  final TestResult result;

  /// Callback when the card is tapped
  final VoidCallback? onTap;

  /// Whether to show in compact mode
  final bool compact;

  const TestResultCard({
    super.key,
    required this.result,
    this.onTap,
    this.compact = false,
  });

  Color _getQualityColor() {
    return AppColors.getSignalColor(result.qualityScore);
  }

  IconData _getQualityIcon() {
    if (result.qualityScore >= 80) return Icons.sentiment_very_satisfied;
    if (result.qualityScore >= 60) return Icons.sentiment_satisfied;
    if (result.qualityScore >= 40) return Icons.sentiment_neutral;
    if (result.qualityScore >= 20) return Icons.sentiment_dissatisfied;
    return Icons.sentiment_very_dissatisfied;
  }

  String _formatTimeAgo(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${timestamp.month}/${timestamp.day}';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _buildCompact(context);
    }
    return _buildFull(context);
  }

  Widget _buildCompact(BuildContext context) {
    final qualityColor = _getQualityColor();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            // Quality indicator dot
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: qualityColor,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: qualityColor.withOpacity(0.5),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Download speed
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    result.formattedDownloadSpeed,
                    style: AppTextStyles.titleMedium,
                  ),
                  Text(
                    'Download',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
            ),
            // Time ago
            Text(
              _formatTimeAgo(result.timestamp),
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFull(BuildContext context) {
    final qualityColor = _getQualityColor();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with quality badge and time
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: qualityColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getQualityIcon(),
                        color: qualityColor,
                        size: 16,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        result.qualityLabel,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: qualityColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Icon(
                  result.networkInfo.isWifi
                      ? Icons.wifi
                      : Icons.signal_cellular_alt,
                  color: AppColors.textTertiary,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatTimeAgo(result.timestamp),
                  style: AppTextStyles.caption,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Speed metrics
            Row(
              children: [
                Expanded(
                  child: _buildMetric(
                    icon: Icons.download,
                    value: result.formattedDownloadSpeed,
                    label: 'Download',
                    color: AppColors.getSpeedColor(result.downloadSpeed),
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: AppColors.border,
                ),
                Expanded(
                  child: _buildMetric(
                    icon: Icons.upload,
                    value: result.formattedUploadSpeed,
                    label: 'Upload',
                    color: AppColors.getSpeedColor(result.uploadSpeed),
                  ),
                ),
                Container(
                  width: 1,
                  height: 40,
                  color: AppColors.border,
                ),
                Expanded(
                  child: _buildMetric(
                    icon: Icons.speed,
                    value: result.formattedLatency,
                    label: 'Ping',
                    color: AppColors.getLatencyColor(result.latency),
                  ),
                ),
              ],
            ),
            // Location info if available
            if (result.locationResult != null ||
                result.networkInfo.connectionName.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    color: AppColors.textTertiary,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      result.networkInfo.connectionName,
                      style: AppTextStyles.caption,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (result.isDeadSpot) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.warning_amber_rounded,
                            color: AppColors.error,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Dead Spot',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetric({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(height: 6),
        Text(
          value,
          style: AppTextStyles.titleSmall.copyWith(color: color),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: AppTextStyles.caption,
        ),
      ],
    );
  }
}
