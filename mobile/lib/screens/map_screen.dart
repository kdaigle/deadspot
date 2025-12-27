import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_marker_cluster/flutter_map_marker_cluster.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../models/test_result.dart';
import '../providers/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/test_result_card.dart';

/// Map screen displaying test results as clustered markers
/// Uses flutter_map with Mapbox tiles
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  final PopupController _popupController = PopupController();

  TestResult? _selectedResult;
  bool _showHeatmap = false;
  String _filterType = 'all'; // 'all', 'dead', 'good', 'excellent'

  // Default center (San Francisco)
  static const LatLng _defaultCenter = LatLng(37.7749, -122.4194);
  static const double _defaultZoom = 13.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          final results = _getFilteredResults(appState.recentResults);

          return Stack(
            children: [
              // Map
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: _getUserLocation(appState) ?? _defaultCenter,
                  initialZoom: _defaultZoom,
                  maxZoom: 18,
                  minZoom: 3,
                  onTap: (_, __) {
                    _popupController.hideAllPopups();
                    setState(() => _selectedResult = null);
                  },
                ),
                children: [
                  // Map tiles layer
                  TileLayer(
                    urlTemplate: _getMapTileUrl(),
                    userAgentPackageName: 'com.deadspot.mobile',
                    tileBuilder: _darkTileBuilder,
                  ),
                  // User location marker
                  if (appState.currentLocation != null)
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: appState.currentLocation!,
                          width: 30,
                          height: 30,
                          child: _buildUserLocationMarker(),
                        ),
                      ],
                    ),
                  // Clustered test result markers
                  MarkerClusterLayerWidget(
                    options: MarkerClusterLayerOptions(
                      maxClusterRadius: 80,
                      size: const Size(50, 50),
                      markers: results.map((result) => _buildResultMarker(result)).toList(),
                      builder: (context, markers) {
                        return _buildClusterMarker(markers.length);
                      },
                      popupOptions: PopupOptions(
                        popupController: _popupController,
                        popupBuilder: (context, marker) {
                          final result = results.firstWhere(
                            (r) => r.location == marker.point,
                            orElse: () => results.first,
                          );
                          return _buildMarkerPopup(result);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              // Top controls
              _buildTopControls(context),
              // Bottom sheet for selected venue
              if (_selectedResult != null) _buildSelectedVenueSheet(),
              // Legend
              _buildLegend(),
            ],
          );
        },
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'center',
            onPressed: _centerOnUserLocation,
            backgroundColor: AppColors.surface,
            child: const Icon(Icons.my_location, color: AppColors.primary),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            heroTag: 'test',
            onPressed: () => Navigator.pushNamed(context, '/test'),
            backgroundColor: AppColors.primary,
            child: const Icon(Icons.add, color: Colors.white),
          ),
        ],
      ),
    );
  }

  String _getMapTileUrl() {
    // Using OpenStreetMap tiles as a fallback
    // In production, use Mapbox: 'https://api.mapbox.com/styles/v1/mapbox/dark-v11/tiles/{z}/{x}/{y}?access_token=YOUR_TOKEN'
    return 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  }

  Widget _darkTileBuilder(BuildContext context, Widget tileWidget, TileImage tile) {
    // Apply dark theme to map tiles
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        -0.2, -0.2, -0.2, 0, 50,
        -0.2, -0.2, -0.2, 0, 50,
        -0.2, -0.2, -0.2, 0, 50,
        0, 0, 0, 1, 0,
      ]),
      child: tileWidget,
    );
  }

  LatLng? _getUserLocation(AppState appState) {
    return appState.currentLocation;
  }

  List<TestResult> _getFilteredResults(List<TestResult> results) {
    switch (_filterType) {
      case 'dead':
        return results.where((r) => r.isDeadSpot).toList();
      case 'good':
        return results.where((r) => r.qualityScore >= 40 && r.qualityScore < 80).toList();
      case 'excellent':
        return results.where((r) => r.qualityScore >= 80).toList();
      default:
        return results;
    }
  }

  Widget _buildUserLocationMarker() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.mapUserLocation,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppColors.mapUserLocation.withOpacity(0.5),
            blurRadius: 10,
            spreadRadius: 3,
          ),
        ],
      ),
    );
  }

  Marker _buildResultMarker(TestResult result) {
    final color = _getMarkerColor(result);

    return Marker(
      point: result.location,
      width: 40,
      height: 40,
      child: GestureDetector(
        onTap: () {
          setState(() => _selectedResult = result);
          _showVenueDetails(result);
        },
        child: Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.5),
                blurRadius: 6,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Center(
            child: Icon(
              result.isDeadSpot
                  ? Icons.warning_rounded
                  : Icons.speed,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClusterMarker(int count) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.9),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.5),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Center(
        child: Text(
          count.toString(),
          style: AppTextStyles.titleSmall.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Color _getMarkerColor(TestResult result) {
    if (result.isDeadSpot) return AppColors.mapDeadzone;
    if (result.qualityScore >= 80) return AppColors.mapGoodzone;
    if (result.qualityScore >= 40) return AppColors.signalFair;
    return AppColors.mapWeakzone;
  }

  Widget _buildMarkerPopup(TestResult result) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _getMarkerColor(result).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(
                  result.networkInfo.isWifi
                      ? Icons.wifi
                      : Icons.signal_cellular_alt,
                  color: _getMarkerColor(result),
                  size: 16,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.networkInfo.connectionName,
                  style: AppTextStyles.labelMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPopupStat('↓', result.formattedDownloadSpeed),
              _buildPopupStat('↑', result.formattedUploadSpeed),
              _buildPopupStat('⏱', result.formattedLatency),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _getMarkerColor(result).withOpacity(0.2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              result.qualityLabel,
              style: AppTextStyles.caption.copyWith(
                color: _getMarkerColor(result),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopupStat(String icon, String value) {
    return Column(
      children: [
        Text(icon, style: const TextStyle(fontSize: 12)),
        Text(value, style: AppTextStyles.labelSmall),
      ],
    );
  }

  Widget _buildTopControls(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search bar and back button
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.2),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search, color: AppColors.textSecondary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            decoration: InputDecoration(
                              hintText: 'Search locations...',
                              hintStyle: AppTextStyles.bodyMedium.copyWith(
                                color: AppColors.textTertiary,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            style: AppTextStyles.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Filter chips
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', 'all'),
                  _buildFilterChip('Dead Spots', 'dead', color: AppColors.error),
                  _buildFilterChip('Good', 'good', color: AppColors.signalFair),
                  _buildFilterChip('Excellent', 'excellent', color: AppColors.success),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, {Color? color}) {
    final isSelected = _filterType == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() => _filterType = selected ? value : 'all');
        },
        backgroundColor: AppColors.surface,
        selectedColor: (color ?? AppColors.primary).withOpacity(0.2),
        checkmarkColor: color ?? AppColors.primary,
        labelStyle: AppTextStyles.labelMedium.copyWith(
          color: isSelected ? (color ?? AppColors.primary) : AppColors.textSecondary,
        ),
        side: BorderSide(
          color: isSelected ? (color ?? AppColors.primary) : AppColors.border,
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Positioned(
      left: 16,
      bottom: 100,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface.withOpacity(0.9),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 8,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Legend',
              style: AppTextStyles.labelMedium,
            ),
            const SizedBox(height: 8),
            _buildLegendItem(AppColors.mapGoodzone, 'Excellent'),
            _buildLegendItem(AppColors.signalFair, 'Good'),
            _buildLegendItem(AppColors.mapWeakzone, 'Poor'),
            _buildLegendItem(AppColors.mapDeadzone, 'Dead Spot'),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedVenueSheet() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 10,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              TestResultCard(result: _selectedResult!),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        // Navigate to location
                      },
                      icon: const Icon(Icons.navigation),
                      label: const Text('Directions'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.pushNamed(context, '/test'),
                      icon: const Icon(Icons.speed),
                      label: const Text('Test Here'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _centerOnUserLocation() {
    final appState = context.read<AppState>();
    if (appState.currentLocation != null) {
      _mapController.move(appState.currentLocation!, 15);
    }
  }

  void _showVenueDetails(TestResult result) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.4,
        minChildSize: 0.2,
        maxChildSize: 0.8,
        expand: false,
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Location Details',
                    style: AppTextStyles.headlineSmall,
                  ),
                  const SizedBox(height: 16),
                  TestResultCard(result: result),
                  const SizedBox(height: 16),
                  // Additional location info would go here
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.cardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow(Icons.location_on, 'Coordinates',
                          '${result.location.latitude.toStringAsFixed(4)}, ${result.location.longitude.toStringAsFixed(4)}'),
                        const Divider(height: 24, color: AppColors.border),
                        _buildInfoRow(Icons.access_time, 'Tested',
                          _formatDateTime(result.timestamp)),
                        const Divider(height: 24, color: AppColors.border),
                        _buildInfoRow(
                          result.networkInfo.isWifi ? Icons.wifi : Icons.signal_cellular_alt,
                          'Network',
                          result.networkInfo.connectionName,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.textSecondary),
        const SizedBox(width: 12),
        Text(label, style: AppTextStyles.bodySmall),
        const Spacer(),
        Text(value, style: AppTextStyles.labelMedium),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inDays == 0) {
      return 'Today at ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (diff.inDays == 1) {
      return 'Yesterday';
    } else if (diff.inDays < 7) {
      return '${diff.inDays} days ago';
    } else {
      return '${dateTime.month}/${dateTime.day}/${dateTime.year}';
    }
  }
}
