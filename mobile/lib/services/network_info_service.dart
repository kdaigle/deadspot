import 'dart:async';
import 'dart:io';

import '../models/network_info.dart';

/// Network info service for detecting network type and connection info
class NetworkInfoService {
  /// Stream controller for network changes
  final StreamController<NetworkInfo> _networkController =
      StreamController<NetworkInfo>.broadcast();

  /// Stream of network info updates
  Stream<NetworkInfo> get networkStream => _networkController.stream;

  /// Current network info
  NetworkInfo? _currentNetworkInfo;

  /// Get current network info
  NetworkInfo? get currentNetworkInfo => _currentNetworkInfo;

  /// Timer for periodic checks
  Timer? _checkTimer;

  /// Initialize the service
  Future<void> initialize() async {
    // Get initial network info
    await refreshNetworkInfo();

    // Start listening for changes
    startListening();
  }

  /// Get current network information
  Future<NetworkInfo> getCurrentNetworkInfo() async {
    try {
      // Check internet connectivity
      final isConnected = await _checkInternetConnection();

      if (!isConnected) {
        final info = NetworkInfo.disconnected();
        _currentNetworkInfo = info;
        _networkController.add(info);
        return info;
      }

      // Determine network type and get details
      final networkInfo = await _buildNetworkInfo();
      _currentNetworkInfo = networkInfo;
      _networkController.add(networkInfo);

      return networkInfo;
    } catch (e) {
      final info = NetworkInfo.disconnected();
      _currentNetworkInfo = info;
      _networkController.add(info);
      return info;
    }
  }

  /// Refresh network info
  Future<void> refreshNetworkInfo() async {
    await getCurrentNetworkInfo();
  }

  /// Start listening to connectivity changes
  void startListening({Duration interval = const Duration(seconds: 5)}) {
    stopListening();
    _checkTimer = Timer.periodic(interval, (_) => refreshNetworkInfo());
  }

  /// Stop listening to connectivity changes
  void stopListening() {
    _checkTimer?.cancel();
    _checkTimer = null;
  }

  /// Check internet connection
  Future<bool> _checkInternetConnection() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 5));
      return result.isNotEmpty && result[0].rawAddress.isNotEmpty;
    } on SocketException catch (_) {
      return false;
    } on TimeoutException catch (_) {
      return false;
    }
  }

  /// Build network info from current state
  Future<NetworkInfo> _buildNetworkInfo() async {
    // Get public IP address
    String? ipAddress;
    try {
      ipAddress = await _getPublicIpAddress();
    } catch (_) {
      // Ignore IP lookup failures
    }

    // For now, we'll create a basic network info
    // In a real implementation, this would use platform-specific APIs
    // to get WiFi SSID, signal strength, carrier info, etc.
    return NetworkInfo(
      type: await _detectNetworkType(),
      isConnected: true,
      wifiSSID: await _getWifiSSID(),
      wifiBSSID: null,
      wifiSignalStrength: await _getWifiSignalStrength(),
      wifiFrequency: null,
      wifiLinkSpeed: null,
      carrierName: await _getCarrierName(),
      mcc: null,
      mnc: null,
      cellularTechnology: await _getCellularTechnology(),
      cellularSignalStrength: await _getCellularSignalStrength(),
      signalASU: null,
      cellId: null,
      lac: null,
      isRoaming: null,
      ipAddress: ipAddress,
      isVpn: await _isVpnActive(),
      timestamp: DateTime.now(),
    );
  }

  /// Detect network type
  Future<NetworkType> _detectNetworkType() async {
    // This is a simplified implementation
    // In production, use connectivity_plus or platform channels
    try {
      // Check WiFi first by looking for local network interfaces
      final interfaces = await NetworkInterface.list();
      for (final interface in interfaces) {
        final name = interface.name.toLowerCase();
        if (name.contains('wlan') || name.contains('wifi') || name.contains('en0')) {
          return NetworkType.wifi;
        }
        if (name.contains('rmnet') || name.contains('pdp') || name.contains('ppp')) {
          return NetworkType.cellular;
        }
        if (name.contains('eth')) {
          return NetworkType.ethernet;
        }
      }
      return NetworkType.unknown;
    } catch (_) {
      return NetworkType.unknown;
    }
  }

  /// Get WiFi SSID
  ///
  /// Note: On iOS, this requires precise location permission.
  /// On Android 8.0+, this requires location permission.
  Future<String?> _getWifiSSID() async {
    // Platform-specific implementation would go here
    // Using wifi_info_flutter or platform channels
    return null;
  }

  /// Get WiFi signal strength
  Future<int?> _getWifiSignalStrength() async {
    // Platform-specific implementation would go here
    return null;
  }

  /// Get cellular carrier name
  Future<String?> _getCarrierName() async {
    // Platform-specific implementation would go here
    // Using carrier_info or platform channels
    return null;
  }

  /// Get cellular technology
  Future<CellularTechnology?> _getCellularTechnology() async {
    // Platform-specific implementation would go here
    return null;
  }

  /// Get cellular signal strength
  Future<int?> _getCellularSignalStrength() async {
    // Platform-specific implementation would go here
    return null;
  }

  /// Check if VPN is active
  Future<bool> _isVpnActive() async {
    try {
      final interfaces = await NetworkInterface.list();
      for (final interface in interfaces) {
        final name = interface.name.toLowerCase();
        if (name.contains('tun') ||
            name.contains('tap') ||
            name.contains('ppp') ||
            name.contains('ipsec') ||
            name.contains('vpn')) {
          return true;
        }
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Get public IP address
  Future<String?> _getPublicIpAddress() async {
    try {
      // Use a simple IP lookup service
      final socket = await Socket.connect('api.ipify.org', 80)
          .timeout(const Duration(seconds: 5));
      socket.write('GET / HTTP/1.1\r\nHost: api.ipify.org\r\nConnection: close\r\n\r\n');
      await socket.flush();

      final response = await socket
          .transform(const SystemEncoding().decoder)
          .join()
          .timeout(const Duration(seconds: 5));

      socket.destroy();

      // Parse IP from response
      final lines = response.split('\n');
      if (lines.isNotEmpty) {
        final lastLine = lines.last.trim();
        // Basic IP validation
        if (RegExp(r'^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$').hasMatch(lastLine)) {
          return lastLine;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Dispose resources
  void dispose() {
    stopListening();
    _networkController.close();
  }
}

/// Extension to check network quality
extension NetworkInfoQuality on NetworkInfo {
  /// Get signal bars (0-4)
  int get signalBars {
    final percent = signalStrengthPercent;
    if (percent == null) return 0;
    if (percent >= 80) return 4;
    if (percent >= 60) return 3;
    if (percent >= 40) return 2;
    if (percent >= 20) return 1;
    return 0;
  }

  /// Check if connection is considered good
  bool get isGoodConnection {
    final percent = signalStrengthPercent;
    return percent != null && percent >= 60;
  }

  /// Check if connection is suitable for speed test
  bool get isSuitableForSpeedTest {
    return isConnected && type != NetworkType.none && type != NetworkType.unknown;
  }
}
