/// Represents a target server for latency testing
class TestTarget {
  /// Unique identifier for the target
  final String id;

  /// Display name of the target
  final String name;

  /// Server hostname or IP address
  final String host;

  /// Port number for testing
  final int port;

  /// Geographic location of the server
  final String location;

  /// Country code (ISO 3166-1 alpha-2)
  final String countryCode;

  /// Server sponsor/provider name
  final String? sponsor;

  /// Distance from user in kilometers
  final double? distanceKm;

  /// Whether this is a preferred/recommended server
  final bool isPreferred;

  /// Whether this server is currently available
  final bool isAvailable;

  /// Average latency to this server in ms (if previously tested)
  final int? averageLatency;

  /// Server capabilities
  final List<String> capabilities;

  const TestTarget({
    required this.id,
    required this.name,
    required this.host,
    required this.port,
    required this.location,
    required this.countryCode,
    this.sponsor,
    this.distanceKm,
    this.isPreferred = false,
    this.isAvailable = true,
    this.averageLatency,
    this.capabilities = const ['download', 'upload', 'latency'],
  });

  /// Create a TestTarget from JSON
  factory TestTarget.fromJson(Map<String, dynamic> json) {
    return TestTarget(
      id: json['id'] as String,
      name: json['name'] as String,
      host: json['host'] as String,
      port: json['port'] as int,
      location: json['location'] as String,
      countryCode: json['countryCode'] as String,
      sponsor: json['sponsor'] as String?,
      distanceKm: (json['distanceKm'] as num?)?.toDouble(),
      isPreferred: json['isPreferred'] as bool? ?? false,
      isAvailable: json['isAvailable'] as bool? ?? true,
      averageLatency: json['averageLatency'] as int?,
      capabilities: (json['capabilities'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          const ['download', 'upload', 'latency'],
    );
  }

  /// Convert TestTarget to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'host': host,
      'port': port,
      'location': location,
      'countryCode': countryCode,
      'sponsor': sponsor,
      'distanceKm': distanceKm,
      'isPreferred': isPreferred,
      'isAvailable': isAvailable,
      'averageLatency': averageLatency,
      'capabilities': capabilities,
    };
  }

  /// Create a copy with updated fields
  TestTarget copyWith({
    String? id,
    String? name,
    String? host,
    int? port,
    String? location,
    String? countryCode,
    String? sponsor,
    double? distanceKm,
    bool? isPreferred,
    bool? isAvailable,
    int? averageLatency,
    List<String>? capabilities,
  }) {
    return TestTarget(
      id: id ?? this.id,
      name: name ?? this.name,
      host: host ?? this.host,
      port: port ?? this.port,
      location: location ?? this.location,
      countryCode: countryCode ?? this.countryCode,
      sponsor: sponsor ?? this.sponsor,
      distanceKm: distanceKm ?? this.distanceKm,
      isPreferred: isPreferred ?? this.isPreferred,
      isAvailable: isAvailable ?? this.isAvailable,
      averageLatency: averageLatency ?? this.averageLatency,
      capabilities: capabilities ?? this.capabilities,
    );
  }

  /// Get formatted distance string
  String get formattedDistance {
    if (distanceKm == null) return 'Unknown';
    if (distanceKm! < 1) {
      return '${(distanceKm! * 1000).round()} m';
    }
    if (distanceKm! < 100) {
      return '${distanceKm!.toStringAsFixed(1)} km';
    }
    return '${distanceKm!.round()} km';
  }

  /// Get formatted latency string
  String get formattedLatency {
    if (averageLatency == null) return '--';
    return '$averageLatency ms';
  }

  /// Check if the target supports a specific capability
  bool hasCapability(String capability) {
    return capabilities.contains(capability);
  }

  /// Get display subtitle
  String get subtitle {
    final parts = <String>[];
    if (sponsor != null) parts.add(sponsor!);
    parts.add(location);
    return parts.join(' - ');
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TestTarget && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'TestTarget(id: $id, name: $name, host: $host, location: $location)';
  }
}
