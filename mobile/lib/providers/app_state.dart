import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/user.dart';
import '../models/test_result.dart';
import '../models/network_info.dart';
import '../services/api_service.dart';
import '../services/location_service.dart';
import '../services/network_info_service.dart';
import '../services/speed_test_service.dart';

/// Application state provider
class AppState extends ChangeNotifier {
  // Services
  late final ApiService _apiService;
  late final LocationService _locationService;
  late final NetworkInfoService _networkInfoService;
  late final SpeedTestService _speedTestService;

  // State
  User? _currentUser;
  NetworkInfo? _currentNetworkInfo;
  LatLng? _currentLocation;
  List<TestResult> _recentResults = [];
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _error;

  // Speed test state
  SpeedTestPhase _testPhase = SpeedTestPhase.idle;
  double _testProgress = 0.0;
  double? _currentSpeed;

  // Stream subscriptions
  StreamSubscription<NetworkInfo>? _networkSubscription;
  StreamSubscription<LatLng>? _locationSubscription;

  // Getters
  User? get currentUser => _currentUser;
  NetworkInfo? get currentNetworkInfo => _currentNetworkInfo;
  LatLng? get currentLocation => _currentLocation;
  List<TestResult> get recentResults => List.unmodifiable(_recentResults);
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get error => _error;
  SpeedTestPhase get testPhase => _testPhase;
  double get testProgress => _testProgress;
  double? get currentSpeed => _currentSpeed;
  bool get isTestRunning => _testPhase != SpeedTestPhase.idle;

  // Computed getters
  int get currentStreak => _currentUser?.stats.currentStreak ?? 0;
  int get bestStreak => _currentUser?.stats.longestStreak ?? currentStreak;
  int get totalTests => _currentUser?.stats.totalTests ?? _recentResults.length;
  int get deadSpotsFound => _currentUser?.stats.deadSpotsFound ??
      _recentResults.where((r) => r.isDeadSpot).length;
  int get uniqueLocations => _currentUser?.stats.uniqueVenues ?? 0;

  // Personal bests
  double get bestDownloadSpeed =>
      _currentUser?.personalBests.downloadSpeed ??
      (_recentResults.isEmpty
          ? 0.0
          : _recentResults
              .map((r) => r.downloadSpeed)
              .reduce((a, b) => a > b ? a : b));
  double get bestUploadSpeed =>
      _currentUser?.personalBests.uploadSpeed ??
      (_recentResults.isEmpty
          ? 0.0
          : _recentResults
              .map((r) => r.uploadSpeed)
              .reduce((a, b) => a > b ? a : b));
  int get bestLatency =>
      _currentUser?.personalBests.latency ??
      (_recentResults.isEmpty
          ? 0
          : _recentResults
              .map((r) => r.latency)
              .reduce((a, b) => a < b ? a : b));

  // Average performance
  double get averageDownloadSpeed => _recentResults.isEmpty
      ? 0.0
      : _recentResults.map((r) => r.downloadSpeed).reduce((a, b) => a + b) /
          _recentResults.length;
  double get averageUploadSpeed => _recentResults.isEmpty
      ? 0.0
      : _recentResults.map((r) => r.uploadSpeed).reduce((a, b) => a + b) /
          _recentResults.length;
  int get averageLatency => _recentResults.isEmpty
      ? 0
      : (_recentResults.map((r) => r.latency).reduce((a, b) => a + b) /
              _recentResults.length)
          .round();

  /// Initialize the app state
  Future<void> initialize() async {
    if (_isInitialized) return;

    _isLoading = true;
    notifyListeners();

    try {
      // Initialize services
      _apiService = ApiService();
      _locationService = LocationService();
      _networkInfoService = NetworkInfoService();
      _speedTestService = SpeedTestService();

      // Load or create user
      await _loadOrCreateUser();

      // Get initial network info
      await _networkInfoService.initialize();
      _currentNetworkInfo = _networkInfoService.currentNetworkInfo;

      // Subscribe to network changes
      _networkSubscription = _networkInfoService.networkStream.listen((info) {
        _currentNetworkInfo = info;
        notifyListeners();
      });

      // Try to get location (if permitted)
      try {
        _currentLocation = await _locationService.getCurrentLocation();
        _locationSubscription = _locationService.locationStream.listen((location) {
          _currentLocation = location;
          notifyListeners();
        });
      } catch (e) {
        // Location permission may not be granted yet
        debugPrint('Location not available: $e');
      }

      // Load recent results
      await _loadRecentResults();

      _isInitialized = true;
      _error = null;
    } catch (e) {
      _error = e.toString();
      debugPrint('Failed to initialize: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load or create user
  Future<void> _loadOrCreateUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('userId');

    if (userId != null) {
      // Try to load user from API
      try {
        _currentUser = await _apiService.getUser(userId);
        return;
      } catch (e) {
        debugPrint('Failed to load user from API: $e');
      }
    }

    // Create a new anonymous user locally
    final uuid = const Uuid();
    final newUserId = uuid.v4();
    final username = 'User${newUserId.substring(0, 6)}';

    _currentUser = User(
      id: newUserId,
      username: username,
      createdAt: DateTime.now(),
    );

    // Save user ID
    await prefs.setString('userId', newUserId);

    // Try to create user on server
    try {
      _currentUser = await _apiService.createUser(username: username);
      await prefs.setString('userId', _currentUser!.id);
    } catch (e) {
      debugPrint('Failed to create user on server: $e');
      // Continue with local user
    }
  }

  /// Load recent test results
  Future<void> _loadRecentResults() async {
    if (_currentUser == null) return;

    try {
      _recentResults = await _apiService.getUserResults(
        _currentUser!.id,
        limit: 20,
      );
    } catch (e) {
      debugPrint('Failed to load results from API: $e');
      // Results will be loaded from local storage in the future
      _recentResults = [];
    }
  }

  /// Run a full speed test
  Future<TestResult?> runSpeedTest() async {
    if (isTestRunning) {
      throw StateError('A test is already running');
    }

    if (_currentUser == null) {
      throw StateError('User not initialized');
    }

    _testPhase = SpeedTestPhase.idle;
    _testProgress = 0.0;
    _currentSpeed = null;
    _error = null;
    notifyListeners();

    try {
      // Get current location if not available
      if (_currentLocation == null) {
        try {
          _currentLocation = await _locationService.getCurrentLocation();
        } catch (e) {
          debugPrint('Location not available: $e');
          // Continue without location
        }
      }

      // Refresh network info
      await _networkInfoService.refreshNetworkInfo();
      _currentNetworkInfo = _networkInfoService.currentNetworkInfo;

      if (_currentNetworkInfo == null || !_currentNetworkInfo!.isConnected) {
        throw StateError('No network connection');
      }

      // Run the speed test
      final result = await _speedTestService.runFullTest(
        onProgress: (phase, progress, speed) {
          _testPhase = phase;
          _testProgress = progress;
          _currentSpeed = speed;
          notifyListeners();
        },
      );

      // Create test result
      final uuid = const Uuid();
      final testResult = TestResult(
        id: uuid.v4(),
        userId: _currentUser!.id,
        timestamp: DateTime.now(),
        downloadSpeed: result.downloadSpeed,
        uploadSpeed: result.uploadSpeed,
        latency: result.latency,
        jitter: result.jitter,
        packetLoss: result.packetLoss,
        location: _currentLocation ?? const LatLng(0, 0),
        networkInfo: _currentNetworkInfo!,
        locationResult: null, // TODO: Add venue lookup
        qualityScore: result.qualityScore,
        testDuration: result.testDuration,
        dataConsumed: result.dataConsumed,
        isDeadSpot: result.isDeadSpot,
      );

      // Add to recent results
      _recentResults.insert(0, testResult);
      if (_recentResults.length > 50) {
        _recentResults = _recentResults.take(50).toList();
      }

      // Update user stats
      _updateUserStats(testResult);

      // Try to sync with server
      _syncResult(testResult);

      _testPhase = SpeedTestPhase.complete;
      notifyListeners();

      return testResult;
    } catch (e) {
      _error = e.toString();
      _testPhase = SpeedTestPhase.error;
      notifyListeners();
      rethrow;
    } finally {
      // Reset test state after a delay
      Future.delayed(const Duration(seconds: 2), () {
        if (_testPhase == SpeedTestPhase.complete ||
            _testPhase == SpeedTestPhase.error) {
          _testPhase = SpeedTestPhase.idle;
          _testProgress = 0.0;
          _currentSpeed = null;
          notifyListeners();
        }
      });
    }
  }

  /// Cancel the current test
  void cancelTest() {
    _speedTestService.cancel();
    _testPhase = SpeedTestPhase.idle;
    _testProgress = 0.0;
    _currentSpeed = null;
    notifyListeners();
  }

  /// Update user stats with new test result
  void _updateUserStats(TestResult result) {
    if (_currentUser == null) return;

    final oldStats = _currentUser!.stats;
    final oldBests = _currentUser!.personalBests;

    // Update stats
    final newStats = oldStats.copyWith(
      totalTests: oldStats.totalTests + 1,
      deadSpotsFound: result.isDeadSpot
          ? oldStats.deadSpotsFound + 1
          : oldStats.deadSpotsFound,
      totalDataConsumed: oldStats.totalDataConsumed + result.dataConsumed,
      lastTestDate: result.timestamp,
      firstTestDate: oldStats.firstTestDate ?? result.timestamp,
    );

    // Update personal bests
    PersonalBests newBests = oldBests;
    if (oldBests.downloadSpeed == null ||
        result.downloadSpeed > oldBests.downloadSpeed!) {
      newBests = newBests.copyWith(downloadSpeed: result.downloadSpeed);
    }
    if (oldBests.uploadSpeed == null ||
        result.uploadSpeed > oldBests.uploadSpeed!) {
      newBests = newBests.copyWith(uploadSpeed: result.uploadSpeed);
    }
    if (oldBests.latency == null || result.latency < oldBests.latency!) {
      newBests = newBests.copyWith(latency: result.latency);
    }
    if (oldBests.qualityScore == null ||
        result.qualityScore > oldBests.qualityScore!) {
      newBests = newBests.copyWith(qualityScore: result.qualityScore);
    }

    _currentUser = _currentUser!.copyWith(
      stats: newStats,
      personalBests: newBests,
    );
    notifyListeners();
  }

  /// Sync result with server
  Future<void> _syncResult(TestResult result) async {
    try {
      final synced = await _apiService.submitResult(result);
      // Update the result with synced status
      final index = _recentResults.indexWhere((r) => r.id == result.id);
      if (index >= 0) {
        _recentResults[index] = synced;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Failed to sync result: $e');
      // Result will be synced later
    }
  }

  /// Refresh network info
  Future<void> refreshNetworkInfo() async {
    await _networkInfoService.refreshNetworkInfo();
    _currentNetworkInfo = _networkInfoService.currentNetworkInfo;
    notifyListeners();
  }

  /// Request location permission and get location
  Future<LatLng?> requestLocation() async {
    try {
      await _locationService.ensurePermission();
      _currentLocation = await _locationService.getCurrentLocation();
      notifyListeners();
      return _currentLocation;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  /// Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  /// Update user profile
  Future<void> updateUser({
    String? username,
    String? displayName,
    String? email,
  }) async {
    if (_currentUser == null) return;

    try {
      _currentUser = await _apiService.updateUser(
        _currentUser!.id,
        username: username,
        displayName: displayName,
        email: email,
      );
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      rethrow;
    }
  }

  /// Logout and clear local data
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userId');

    _currentUser = null;
    _recentResults = [];
    _isInitialized = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _networkSubscription?.cancel();
    _locationSubscription?.cancel();
    _networkInfoService.dispose();
    _locationService.dispose();
    _speedTestService.dispose();
    _apiService.dispose();
    super.dispose();
  }
}
