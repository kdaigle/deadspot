import 'package:latlong2/latlong.dart';
import 'network_info.dart';
import 'location_result.dart';

/// Represents the result of a network speed test
class TestResult {
  /// Unique identifier for the test
  final String id;

  /// User ID who performed the test
  final String userId;

  /// Timestamp when the test was performed
  final DateTime timestamp;

  /// Download speed in Mbps
  final double downloadSpeed;

  /// Upload speed in Mbps
  final double uploadSpeed;

  /// Latency in milliseconds
  final int latency;

  /// Jitter in milliseconds
  final int jitter;

  /// Packet loss percentage (0-100)
  final double packetLoss;

  /// Geographic location where the test was performed
  final LatLng location;

  /// Network information at the time of test
  final NetworkInfo networkInfo;

  /// Location/venue information
  final LocationResult? locationResult;

  /// Signal strength (-120 to 0 dBm)
  final int? signalStrength;

  /// Overall quality score (0-100)
  final int qualityScore;

  /// Whether this test was synced with the server
  final bool isSynced;

  /// Server ID used for the test
  final String? serverId;

  /// Server name used for the test
  final String? serverName;

  /// Test duration in seconds
  final double testDuration;

  /// Data consumed during test in MB
  final double dataConsumed;

  /// Whether this is a dead spot (very poor connectivity)
  final bool isDeadSpot;

  /// Optional notes from the user
  final String? notes;

  const TestResult({
    required this.id,
    required this.userId,
    required this.timestamp,
    required this.downloadSpeed,
    required this.uploadSpeed,
    required this.latency,
    required this.jitter,
    required this.packetLoss,
    required this.location,
    required this.networkInfo,
    this.locationResult,
    this.signalStrength,
    required this.qualityScore,
    this.isSynced = false,
    this.serverId,
    this.serverName,
    required this.testDuration,
    required this.dataConsumed,
    required this.isDeadSpot,
    this.notes,
  });

  /// Create a TestResult from JSON
  factory TestResult.fromJson(Map<String, dynamic> json) {
    return TestResult(
      id: json['id'] as String,
      userId: json['userId'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      downloadSpeed: (json['downloadSpeed'] as num).toDouble(),
      uploadSpeed: (json['uploadSpeed'] as num).toDouble(),
      latency: json['latency'] as int,
      jitter: json['jitter'] as int,
      packetLoss: (json['packetLoss'] as num).toDouble(),
      location: LatLng(
        (json['latitude'] as num).toDouble(),
        (json['longitude'] as num).toDouble(),
      ),
      networkInfo: NetworkInfo.fromJson(json['networkInfo'] as Map<String, dynamic>),
      locationResult: json['locationResult'] != null
          ? LocationResult.fromJson(json['locationResult'] as Map<String, dynamic>)
          : null,
      signalStrength: json['signalStrength'] as int?,
      qualityScore: json['qualityScore'] as int,
      isSynced: json['isSynced'] as bool? ?? false,
      serverId: json['serverId'] as String?,
      serverName: json['serverName'] as String?,
      testDuration: (json['testDuration'] as num).toDouble(),
      dataConsumed: (json['dataConsumed'] as num).toDouble(),
      isDeadSpot: json['isDeadSpot'] as bool,
      notes: json['notes'] as String?,
    );
  }

  /// Convert TestResult to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'timestamp': timestamp.toIso8601String(),
      'downloadSpeed': downloadSpeed,
      'uploadSpeed': uploadSpeed,
      'latency': latency,
      'jitter': jitter,
      'packetLoss': packetLoss,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'networkInfo': networkInfo.toJson(),
      'locationResult': locationResult?.toJson(),
      'signalStrength': signalStrength,
      'qualityScore': qualityScore,
      'isSynced': isSynced,
      'serverId': serverId,
      'serverName': serverName,
      'testDuration': testDuration,
      'dataConsumed': dataConsumed,
      'isDeadSpot': isDeadSpot,
      'notes': notes,
    };
  }

  /// Create a copy with updated fields
  TestResult copyWith({
    String? id,
    String? userId,
    DateTime? timestamp,
    double? downloadSpeed,
    double? uploadSpeed,
    int? latency,
    int? jitter,
    double? packetLoss,
    LatLng? location,
    NetworkInfo? networkInfo,
    LocationResult? locationResult,
    int? signalStrength,
    int? qualityScore,
    bool? isSynced,
    String? serverId,
    String? serverName,
    double? testDuration,
    double? dataConsumed,
    bool? isDeadSpot,
    String? notes,
  }) {
    return TestResult(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      timestamp: timestamp ?? this.timestamp,
      downloadSpeed: downloadSpeed ?? this.downloadSpeed,
      uploadSpeed: uploadSpeed ?? this.uploadSpeed,
      latency: latency ?? this.latency,
      jitter: jitter ?? this.jitter,
      packetLoss: packetLoss ?? this.packetLoss,
      location: location ?? this.location,
      networkInfo: networkInfo ?? this.networkInfo,
      locationResult: locationResult ?? this.locationResult,
      signalStrength: signalStrength ?? this.signalStrength,
      qualityScore: qualityScore ?? this.qualityScore,
      isSynced: isSynced ?? this.isSynced,
      serverId: serverId ?? this.serverId,
      serverName: serverName ?? this.serverName,
      testDuration: testDuration ?? this.testDuration,
      dataConsumed: dataConsumed ?? this.dataConsumed,
      isDeadSpot: isDeadSpot ?? this.isDeadSpot,
      notes: notes ?? this.notes,
    );
  }

  /// Get a human-readable quality label
  String get qualityLabel {
    if (qualityScore >= 80) return 'Excellent';
    if (qualityScore >= 60) return 'Good';
    if (qualityScore >= 40) return 'Fair';
    if (qualityScore >= 20) return 'Poor';
    return 'Dead Spot';
  }

  /// Get formatted download speed string
  String get formattedDownloadSpeed {
    if (downloadSpeed >= 1000) {
      return '${(downloadSpeed / 1000).toStringAsFixed(1)} Gbps';
    }
    return '${downloadSpeed.toStringAsFixed(1)} Mbps';
  }

  /// Get formatted upload speed string
  String get formattedUploadSpeed {
    if (uploadSpeed >= 1000) {
      return '${(uploadSpeed / 1000).toStringAsFixed(1)} Gbps';
    }
    return '${uploadSpeed.toStringAsFixed(1)} Mbps';
  }

  /// Get formatted latency string
  String get formattedLatency => '$latency ms';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TestResult && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'TestResult(id: $id, download: $downloadSpeed Mbps, upload: $uploadSpeed Mbps, latency: $latency ms)';
  }
}
