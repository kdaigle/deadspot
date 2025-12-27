import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Generic stat display card with icon, value, label, and optional trend indicator
class StatsCard extends StatelessWidget {
  /// Icon to display
  final IconData icon;

  /// Main value to display
  final String value;

  /// Label describing the stat
  final String label;

  /// Optional trend value (positive = up, negative = down, null = no trend)
  final double? trend;

  /// Optional trend label (e.g., "vs last week")
  final String? trendLabel;

  /// Background color for the icon container
  final Color? iconBackgroundColor;

  /// Icon color
  final Color? iconColor;

  /// Callback when the card is tapped
  final VoidCallback? onTap;

  /// Whether to use compact layout
  final bool compact;

  const StatsCard({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    this.trend,
    this.trendLabel,
    this.iconBackgroundColor,
    this.iconColor,
    this.onTap,
    this.compact = false,
  });

  Widget _buildTrendIndicator() {
    if (trend == null) return const SizedBox.shrink();

    final isPositive = trend! > 0;
    final isNeutral = trend == 0;
    final trendColor = isNeutral
        ? AppColors.textTertiary
        : (isPositive ? AppColors.success : AppColors.error);
    final trendIcon = isNeutral
        ? Icons.remove
        : (isPositive ? Icons.trending_up : Icons.trending_down);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          trendIcon,
          color: trendColor,
          size: 14,
        ),
        const SizedBox(width: 2),
        Text(
          '${trend! > 0 ? '+' : ''}${trend!.toStringAsFixed(1)}%',
          style: AppTextStyles.caption.copyWith(
            color: trendColor,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (trendLabel != null) ...[
          const SizedBox(width: 4),
          Text(
            trendLabel!,
            style: AppTextStyles.caption,
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = iconBackgroundColor ?? AppColors.primary.withOpacity(0.15);
    final icColor = iconColor ?? AppColors.primary;

    if (compact) {
      return _buildCompact(bgColor, icColor);
    }
    return _buildFull(bgColor, icColor);
  }

  Widget _buildCompact(Color bgColor, Color icColor) {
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
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: icColor, size: 18),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: AppTextStyles.titleMedium),
                Text(label, style: AppTextStyles.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFull(Color bgColor, Color icColor) {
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
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: icColor, size: 22),
                ),
                const Spacer(),
                if (trend != null) _buildTrendIndicator(),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              value,
              style: AppTextStyles.statValue,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppTextStyles.statLabel,
            ),
          ],
        ),
      ),
    );
  }
}

/// A row of small stats displayed horizontally
class StatsRow extends StatelessWidget {
  final List<StatItem> stats;

  const StatsRow({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: stats.asMap().entries.map((entry) {
          final index = entry.key;
          final stat = entry.value;

          return Expanded(
            child: Row(
              children: [
                if (index > 0)
                  Container(
                    width: 1,
                    height: 40,
                    margin: const EdgeInsets.only(right: 12),
                    color: AppColors.border,
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            stat.icon,
                            color: stat.color ?? AppColors.primary,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            stat.value,
                            style: AppTextStyles.titleMedium.copyWith(
                              color: stat.color,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        stat.label,
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Individual stat item for StatsRow
class StatItem {
  final IconData icon;
  final String value;
  final String label;
  final Color? color;

  const StatItem({
    required this.icon,
    required this.value,
    required this.label,
    this.color,
  });
}

/// Achievement/badge card for gamification
class AchievementCard extends StatelessWidget {
  final String title;
  final String description;
  final IconData icon;
  final bool isUnlocked;
  final double? progress;
  final VoidCallback? onTap;

  const AchievementCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    this.isUnlocked = false,
    this.progress,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isUnlocked ? AppColors.success : AppColors.textTertiary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isUnlocked ? AppColors.success.withOpacity(0.3) : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.titleSmall.copyWith(
                      color: isUnlocked ? AppColors.textPrimary : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: AppTextStyles.caption,
                  ),
                  if (progress != null && !isUnlocked) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress,
                        backgroundColor: AppColors.surface,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary.withOpacity(0.7),
                        ),
                        minHeight: 4,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (isUnlocked)
              Icon(
                Icons.check_circle,
                color: AppColors.success,
                size: 24,
              )
            else if (progress != null)
              Text(
                '${(progress! * 100).toInt()}%',
                style: AppTextStyles.labelSmall.copyWith(
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Streak display widget with flame animation
class StreakDisplay extends StatelessWidget {
  final int currentStreak;
  final int bestStreak;
  final bool isActive;

  const StreakDisplay({
    super.key,
    required this.currentStreak,
    required this.bestStreak,
    this.isActive = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = isActive ? AppColors.warning : AppColors.textTertiary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: isActive
            ? LinearGradient(
                colors: [
                  AppColors.warning.withOpacity(0.15),
                  AppColors.warningDark.withOpacity(0.1),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: isActive ? null : AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? AppColors.warning.withOpacity(0.3) : AppColors.border,
        ),
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              if (isActive)
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.warning.withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.local_fire_department,
                  color: color,
                  size: 28,
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$currentStreak',
                      style: AppTextStyles.statValue.copyWith(
                        color: color,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      currentStreak == 1 ? 'day' : 'days',
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Text(
                  isActive ? 'Current Streak' : 'Streak paused',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.emoji_events,
                    color: AppColors.textSecondary,
                    size: 14,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$bestStreak',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              Text(
                'Best streak',
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
