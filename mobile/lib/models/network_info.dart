/// Enum representing the type of network connection
enum NetworkType {
  wifi,
  cellular,
  ethernet,
  unknown,
  none,
}

/// Enum representing cellular network technology
enum CellularTechnology {
  lte,      // 4G LTE
  nr,       // 5G NR
  wcdma,    // 3G WCDMA/UMTS
  gsm,      // 2G GSM
  cdma,     // CDMA
  evdo,     // EV-DO
  hsdpa,    // 3.5G HSDPA
  hsupa,    // 3.5G HSUPA
  hspa,     // 3.5G HSPA
  edge,     // 2.5G EDGE
  gprs,     // 2G GPRS
  unknown,
}

/// Represents network connection information
class NetworkInfo {
  /// Type of network connection
  final NetworkType type;

  /// Whether connected to the internet
  final bool isConnected;

  /// WiFi SSID (if connected to WiFi)
  final String? wifiSSID;

  /// WiFi BSSID/MAC address (if connected to WiFi)
  final String? wifiBSSID;

  /// WiFi signal strength in dBm
  final int? wifiSignalStrength;

  /// WiFi frequency in MHz (2.4GHz or 5GHz band)
  final int? wifiFrequency;

  /// WiFi link speed in Mbps
  final int? wifiLinkSpeed;

  /// Cellular carrier name
  final String? carrierName;

  /// Mobile Country Code
  final String? mcc;

  /// Mobile Network Code
  final String? mnc;

  /// Cellular network technology (LTE, 5G, etc.)
  final CellularTechnology? cellularTechnology;

  /// Cellular signal strength in dBm
  final int? cellularSignalStrength;

  /// Signal quality as ASU (Arbitrary Strength Unit)
  final int? signalASU;

  /// Cell ID
  final int? cellId;

  /// Location Area Code
  final int? lac;

  /// Whether data roaming is enabled
  final bool? isRoaming;

  /// IP address
  final String? ipAddress;

  /// Whether using VPN
  final bool isVpn;

  /// Timestamp of this network info
  final DateTime timestamp;

  const NetworkInfo({
    required this.type,
    required this.isConnected,
    this.wifiSSID,
    this.wifiBSSID,
    this.wifiSignalStrength,
    this.wifiFrequency,
    this.wifiLinkSpeed,
    this.carrierName,
    this.mcc,
    this.mnc,
    this.cellularTechnology,
    this.cellularSignalStrength,
    this.signalASU,
    this.cellId,
    this.lac,
    this.isRoaming,
    this.ipAddress,
    this.isVpn = false,
    required this.timestamp,
  });

  /// Create a NetworkInfo from JSON
  factory NetworkInfo.fromJson(Map<String, dynamic> json) {
    return NetworkInfo(
      type: NetworkType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => NetworkType.unknown,
      ),
      isConnected: json['isConnected'] as bool,
      wifiSSID: json['wifiSSID'] as String?,
      wifiBSSID: json['wifiBSSID'] as String?,
      wifiSignalStrength: json['wifiSignalStrength'] as int?,
      wifiFrequency: json['wifiFrequency'] as int?,
      wifiLinkSpeed: json['wifiLinkSpeed'] as int?,
      carrierName: json['carrierName'] as String?,
      mcc: json['mcc'] as String?,
      mnc: json['mnc'] as String?,
      cellularTechnology: json['cellularTechnology'] != null
          ? CellularTechnology.values.firstWhere(
              (e) => e.name == json['cellularTechnology'],
              orElse: () => CellularTechnology.unknown,
            )
          : null,
      cellularSignalStrength: json['cellularSignalStrength'] as int?,
      signalASU: json['signalASU'] as int?,
      cellId: json['cellId'] as int?,
      lac: json['lac'] as int?,
      isRoaming: json['isRoaming'] as bool?,
      ipAddress: json['ipAddress'] as String?,
      isVpn: json['isVpn'] as bool? ?? false,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  /// Convert NetworkInfo to JSON
  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'isConnected': isConnected,
      'wifiSSID': wifiSSID,
      'wifiBSSID': wifiBSSID,
      'wifiSignalStrength': wifiSignalStrength,
      'wifiFrequency': wifiFrequency,
      'wifiLinkSpeed': wifiLinkSpeed,
      'carrierName': carrierName,
      'mcc': mcc,
      'mnc': mnc,
      'cellularTechnology': cellularTechnology?.name,
      'cellularSignalStrength': cellularSignalStrength,
      'signalASU': signalASU,
      'cellId': cellId,
      'lac': lac,
      'isRoaming': isRoaming,
      'ipAddress': ipAddress,
      'isVpn': isVpn,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  NetworkInfo copyWith({
    NetworkType? type,
    bool? isConnected,
    String? wifiSSID,
    String? wifiBSSID,
    int? wifiSignalStrength,
    int? wifiFrequency,
    int? wifiLinkSpeed,
    String? carrierName,
    String? mcc,
    String? mnc,
    CellularTechnology? cellularTechnology,
    int? cellularSignalStrength,
    int? signalASU,
    int? cellId,
    int? lac,
    bool? isRoaming,
    String? ipAddress,
    bool? isVpn,
    DateTime? timestamp,
  }) {
    return NetworkInfo(
      type: type ?? this.type,
      isConnected: isConnected ?? this.isConnected,
      wifiSSID: wifiSSID ?? this.wifiSSID,
      wifiBSSID: wifiBSSID ?? this.wifiBSSID,
      wifiSignalStrength: wifiSignalStrength ?? this.wifiSignalStrength,
      wifiFrequency: wifiFrequency ?? this.wifiFrequency,
      wifiLinkSpeed: wifiLinkSpeed ?? this.wifiLinkSpeed,
      carrierName: carrierName ?? this.carrierName,
      mcc: mcc ?? this.mcc,
      mnc: mnc ?? this.mnc,
      cellularTechnology: cellularTechnology ?? this.cellularTechnology,
      cellularSignalStrength: cellularSignalStrength ?? this.cellularSignalStrength,
      signalASU: signalASU ?? this.signalASU,
      cellId: cellId ?? this.cellId,
      lac: lac ?? this.lac,
      isRoaming: isRoaming ?? this.isRoaming,
      ipAddress: ipAddress ?? this.ipAddress,
      isVpn: isVpn ?? this.isVpn,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  /// Get a human-readable network type string
  String get typeDisplayName {
    switch (type) {
      case NetworkType.wifi:
        return 'WiFi';
      case NetworkType.cellular:
        return cellularTechnologyDisplayName;
      case NetworkType.ethernet:
        return 'Ethernet';
      case NetworkType.unknown:
        return 'Unknown';
      case NetworkType.none:
        return 'No Connection';
    }
  }

  /// Get the cellular technology display name
  String get cellularTechnologyDisplayName {
    switch (cellularTechnology) {
      case CellularTechnology.nr:
        return '5G';
      case CellularTechnology.lte:
        return '4G LTE';
      case CellularTechnology.hsdpa:
      case CellularTechnology.hsupa:
      case CellularTechnology.hspa:
        return '3.5G';
      case CellularTechnology.wcdma:
        return '3G';
      case CellularTechnology.edge:
        return '2.5G';
      case CellularTechnology.gsm:
      case CellularTechnology.gprs:
        return '2G';
      case CellularTechnology.cdma:
      case CellularTechnology.evdo:
        return 'CDMA';
      case CellularTechnology.unknown:
      case null:
        return 'Cellular';
    }
  }

  /// Get the signal strength as a percentage (0-100)
  int? get signalStrengthPercent {
    final strength = type == NetworkType.wifi
        ? wifiSignalStrength
        : cellularSignalStrength;

    if (strength == null) return null;

    // Convert dBm to percentage
    // WiFi: -100 dBm (0%) to -30 dBm (100%)
    // Cellular: -120 dBm (0%) to -50 dBm (100%)
    final minDbm = type == NetworkType.wifi ? -100 : -120;
    final maxDbm = type == NetworkType.wifi ? -30 : -50;

    final percentage = ((strength - minDbm) / (maxDbm - minDbm) * 100)
        .clamp(0, 100)
        .round();
    return percentage;
  }

  /// Get signal quality description
  String get signalQualityDescription {
    final percent = signalStrengthPercent;
    if (percent == null) return 'Unknown';
    if (percent >= 80) return 'Excellent';
    if (percent >= 60) return 'Good';
    if (percent >= 40) return 'Fair';
    if (percent >= 20) return 'Poor';
    return 'Very Poor';
  }

  /// Get WiFi frequency band description
  String? get wifiFrequencyBand {
    if (wifiFrequency == null) return null;
    if (wifiFrequency! >= 5000) return '5 GHz';
    if (wifiFrequency! >= 2400) return '2.4 GHz';
    return 'Unknown';
  }

  /// Check if this is a WiFi connection
  bool get isWifi => type == NetworkType.wifi;

  /// Check if this is a cellular connection
  bool get isCellular => type == NetworkType.cellular;

  /// Get connection name (SSID or carrier)
  String get connectionName {
    if (type == NetworkType.wifi) {
      return wifiSSID ?? 'Unknown WiFi';
    } else if (type == NetworkType.cellular) {
      return carrierName ?? 'Unknown Carrier';
    }
    return typeDisplayName;
  }

  /// Create disconnected network info
  factory NetworkInfo.disconnected() {
    return NetworkInfo(
      type: NetworkType.none,
      isConnected: false,
      timestamp: DateTime.now(),
    );
  }

  @override
  String toString() {
    return 'NetworkInfo(type: $typeDisplayName, connected: $isConnected, signal: $signalStrengthPercent%)';
  }
}
