import 'package:flutter/material.dart';
import '../models/network_info.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Card widget displaying current network connection status
/// Shows connection type (WiFi/Cellular), signal strength, and network name
class NetworkStatusCard extends StatelessWidget {
  /// Current network information
  final NetworkInfo networkInfo;

  /// Callback when the card is tapped
  final VoidCallback? onTap;

  /// Whether to show a compact version
  final bool compact;

  const NetworkStatusCard({
    super.key,
    required this.networkInfo,
    this.onTap,
    this.compact = false,
  });

  IconData _getNetworkIcon() {
    switch (networkInfo.type) {
      case NetworkType.wifi:
        return Icons.wifi;
      case NetworkType.cellular:
        return Icons.signal_cellular_alt;
      case NetworkType.ethernet:
        return Icons.lan;
      case NetworkType.none:
        return Icons.signal_wifi_off;
      case NetworkType.unknown:
        return Icons.help_outline;
    }
  }

  Color _getSignalColor() {
    final percent = networkInfo.signalStrengthPercent;
    if (percent == null) return AppColors.textTertiary;
    return AppColors.getSignalColor(percent);
  }

  Widget _buildSignalBars() {
    final percent = networkInfo.signalStrengthPercent ?? 0;
    final bars = <Widget>[];
    final thresholds = [20, 40, 60, 80];

    for (int i = 0; i < 4; i++) {
      final isActive = percent >= thresholds[i];
      final height = 8.0 + (i * 4.0);

      bars.add(
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: 4,
          height: height,
          margin: const EdgeInsets.symmetric(horizontal: 1),
          decoration: BoxDecoration(
            color: isActive ? _getSignalColor() : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: bars,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return _buildCompact(context);
    }
    return _buildFull(context);
  }

  Widget _buildCompact(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getNetworkIcon(),
            color: networkInfo.isConnected
                ? _getSignalColor()
                : AppColors.textTertiary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Text(
            networkInfo.connectionName,
            style: AppTextStyles.labelMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildFull(BuildContext context) {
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
                    color: networkInfo.isConnected
                        ? _getSignalColor().withOpacity(0.15)
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getNetworkIcon(),
                    color: networkInfo.isConnected
                        ? _getSignalColor()
                        : AppColors.textTertiary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        networkInfo.connectionName,
                        style: AppTextStyles.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        networkInfo.typeDisplayName,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildSignalBars(),
                    const SizedBox(height: 4),
                    Text(
                      networkInfo.signalQualityDescription,
                      style: AppTextStyles.caption.copyWith(
                        color: _getSignalColor(),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (networkInfo.isConnected) ...[
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: 12),
              _buildInfoRow(),
            ],
            if (!networkInfo.isConnected) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.error.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: AppColors.error,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'No internet connection',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow() {
    final infoItems = <Widget>[];

    if (networkInfo.isWifi) {
      if (networkInfo.wifiFrequencyBand != null) {
        infoItems.add(_buildInfoChip(
          Icons.frequency,
          networkInfo.wifiFrequencyBand!,
        ));
      }
      if (networkInfo.wifiLinkSpeed != null) {
        infoItems.add(_buildInfoChip(
          Icons.speed,
          '${networkInfo.wifiLinkSpeed} Mbps',
        ));
      }
    }

    if (networkInfo.isCellular) {
      infoItems.add(_buildInfoChip(
        Icons.cell_tower,
        networkInfo.cellularTechnologyDisplayName,
      ));
      if (networkInfo.isRoaming == true) {
        infoItems.add(_buildInfoChip(
          Icons.travel_explore,
          'Roaming',
          color: AppColors.warning,
        ));
      }
    }

    if (networkInfo.isVpn) {
      infoItems.add(_buildInfoChip(
        Icons.vpn_key,
        'VPN',
        color: AppColors.primary,
      ));
    }

    if (infoItems.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: infoItems,
    );
  }

  Widget _buildInfoChip(IconData icon, String label, {Color? color}) {
    final chipColor = color ?? AppColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: chipColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: chipColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(color: chipColor),
          ),
        ],
      ),
    );
  }
}
