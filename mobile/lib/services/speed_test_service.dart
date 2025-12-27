import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// Progress callback for speed test phases
typedef SpeedTestProgressCallback = void Function(
  SpeedTestPhase phase,
  double progress,
  double? currentSpeed,
);

/// Enum for speed test phases
enum SpeedTestPhase {
  idle,
  ping,
  download,
  upload,
  complete,
  error,
}

/// Result of a speed test
class SpeedTestResult {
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

  /// Test duration in seconds
  final double testDuration;

  /// Data consumed during test in MB
  final double dataConsumed;

  const SpeedTestResult({
    required this.downloadSpeed,
    required this.uploadSpeed,
    required this.latency,
    required this.jitter,
    required this.packetLoss,
    required this.testDuration,
    required this.dataConsumed,
  });

  /// Calculate quality score (0-100)
  int get qualityScore {
    // Weighted scoring:
    // - Download speed: 40%
    // - Upload speed: 20%
    // - Latency: 30%
    // - Packet loss: 10%

    // Download score (0-100): 100 Mbps = 100
    final downloadScore = (downloadSpeed / 100 * 100).clamp(0, 100);

    // Upload score (0-100): 50 Mbps = 100
    final uploadScore = (uploadSpeed / 50 * 100).clamp(0, 100);

    // Latency score (0-100): 20ms = 100, 200ms = 0
    final latencyScore = ((200 - latency) / 180 * 100).clamp(0, 100);

    // Packet loss score (0-100): 0% = 100, 10% = 0
    final packetLossScore = ((10 - packetLoss) / 10 * 100).clamp(0, 100);

    final score = (downloadScore * 0.4 +
            uploadScore * 0.2 +
            latencyScore * 0.3 +
            packetLossScore * 0.1)
        .round();

    return score.clamp(0, 100);
  }

  /// Check if this is considered a dead spot
  bool get isDeadSpot => qualityScore < 20;
}

/// Speed test service for measuring network performance
class SpeedTestService {
  /// Default test server URL
  static const String _defaultTestServer = 'https://speedtest.deadspot.app';

  /// Test server URL
  final String testServer;

  /// HTTP client
  final http.Client _client;

  /// Current phase of the test
  SpeedTestPhase _currentPhase = SpeedTestPhase.idle;

  /// Whether a test is currently running
  bool _isRunning = false;

  /// Cancellation flag
  bool _cancelled = false;

  SpeedTestService({
    http.Client? client,
    String? testServer,
  })  : _client = client ?? http.Client(),
        testServer = testServer ?? _defaultTestServer;

  /// Get current test phase
  SpeedTestPhase get currentPhase => _currentPhase;

  /// Check if a test is running
  bool get isRunning => _isRunning;

  /// Cancel the current test
  void cancel() {
    _cancelled = true;
  }

  /// Run ping/latency test
  ///
  /// Performs 20 ping samples and returns the median latency.
  Future<PingResult> pingTest({
    SpeedTestProgressCallback? onProgress,
    int sampleCount = 20,
  }) async {
    _currentPhase = SpeedTestPhase.ping;
    final latencies = <int>[];
    final uri = Uri.parse('$testServer/ping');

    for (int i = 0; i < sampleCount; i++) {
      if (_cancelled) break;

      final startTime = DateTime.now();
      try {
        await _client.get(uri).timeout(const Duration(seconds: 5));
        final endTime = DateTime.now();
        final latency = endTime.difference(startTime).inMilliseconds;
        latencies.add(latency);
      } catch (_) {
        // Failed ping - record as packet loss
      }

      // Report progress
      onProgress?.call(
        SpeedTestPhase.ping,
        (i + 1) / sampleCount,
        latencies.isNotEmpty ? latencies.last.toDouble() : null,
      );

      // Small delay between pings
      await Future.delayed(const Duration(milliseconds: 100));
    }

    if (latencies.isEmpty) {
      throw SpeedTestException('All ping requests failed');
    }

    // Calculate statistics
    latencies.sort();
    final median = latencies[latencies.length ~/ 2];

    // Calculate jitter (average deviation from median)
    final deviations = latencies.map((l) => (l - median).abs()).toList();
    final jitter = deviations.reduce((a, b) => a + b) ~/ deviations.length;

    // Calculate packet loss
    final packetLoss = (sampleCount - latencies.length) / sampleCount * 100;

    return PingResult(
      latency: median,
      jitter: jitter,
      packetLoss: packetLoss,
      samples: latencies,
    );
  }

  /// Run download speed test
  ///
  /// Downloads data in chunks and measures throughput.
  Future<double> downloadTest({
    SpeedTestProgressCallback? onProgress,
    Duration duration = const Duration(seconds: 10),
  }) async {
    _currentPhase = SpeedTestPhase.download;
    final uri = Uri.parse('$testServer/download');
    final stopwatch = Stopwatch()..start();
    int totalBytes = 0;
    final List<double> speedSamples = [];

    while (stopwatch.elapsed < duration && !_cancelled) {
      try {
        final request = http.Request('GET', uri);
        final response = await _client.send(request);

        await for (final chunk in response.stream) {
          if (_cancelled) break;
          totalBytes += chunk.length;

          // Calculate current speed
          final elapsedSeconds = stopwatch.elapsedMilliseconds / 1000;
          if (elapsedSeconds > 0) {
            final currentSpeed = (totalBytes * 8) / (elapsedSeconds * 1000000); // Mbps
            speedSamples.add(currentSpeed);

            onProgress?.call(
              SpeedTestPhase.download,
              (stopwatch.elapsed.inMilliseconds / duration.inMilliseconds).clamp(0, 1),
              currentSpeed,
            );
          }

          if (stopwatch.elapsed >= duration) break;
        }
      } catch (e) {
        // Continue if we have some data, otherwise throw
        if (totalBytes == 0) {
          throw SpeedTestException('Download test failed: $e');
        }
        break;
      }
    }

    stopwatch.stop();

    if (totalBytes == 0) {
      throw SpeedTestException('No data downloaded');
    }

    // Calculate average speed (bits/second to Mbps)
    final elapsedSeconds = stopwatch.elapsedMilliseconds / 1000;
    final averageSpeed = (totalBytes * 8) / (elapsedSeconds * 1000000);

    return averageSpeed;
  }

  /// Run upload speed test
  ///
  /// Uploads data in chunks and measures throughput.
  Future<double> uploadTest({
    SpeedTestProgressCallback? onProgress,
    Duration duration = const Duration(seconds: 10),
  }) async {
    _currentPhase = SpeedTestPhase.upload;
    final uri = Uri.parse('$testServer/upload');
    final stopwatch = Stopwatch()..start();
    int totalBytes = 0;
    final chunkSize = 1024 * 1024; // 1 MB chunks
    final random = Random();

    while (stopwatch.elapsed < duration && !_cancelled) {
      try {
        // Generate random data
        final data = Uint8List(chunkSize);
        for (int i = 0; i < chunkSize; i++) {
          data[i] = random.nextInt(256);
        }

        final request = http.MultipartRequest('POST', uri);
        request.files.add(http.MultipartFile.fromBytes(
          'file',
          data,
          filename: 'speedtest.bin',
        ));

        final streamedResponse = await _client.send(request);
        await streamedResponse.stream.drain();

        totalBytes += chunkSize;

        // Calculate current speed
        final elapsedSeconds = stopwatch.elapsedMilliseconds / 1000;
        if (elapsedSeconds > 0) {
          final currentSpeed = (totalBytes * 8) / (elapsedSeconds * 1000000); // Mbps

          onProgress?.call(
            SpeedTestPhase.upload,
            (stopwatch.elapsed.inMilliseconds / duration.inMilliseconds).clamp(0, 1),
            currentSpeed,
          );
        }
      } catch (e) {
        // Continue if we have some data, otherwise throw
        if (totalBytes == 0) {
          throw SpeedTestException('Upload test failed: $e');
        }
        break;
      }
    }

    stopwatch.stop();

    if (totalBytes == 0) {
      throw SpeedTestException('No data uploaded');
    }

    // Calculate average speed (bits/second to Mbps)
    final elapsedSeconds = stopwatch.elapsedMilliseconds / 1000;
    final averageSpeed = (totalBytes * 8) / (elapsedSeconds * 1000000);

    return averageSpeed;
  }

  /// Run full speed test
  ///
  /// Orchestrates ping, download, and upload tests.
  Future<SpeedTestResult> runFullTest({
    SpeedTestProgressCallback? onProgress,
    Duration downloadDuration = const Duration(seconds: 10),
    Duration uploadDuration = const Duration(seconds: 10),
    int pingSamples = 20,
  }) async {
    if (_isRunning) {
      throw SpeedTestException('A test is already running');
    }

    _isRunning = true;
    _cancelled = false;
    final overallStopwatch = Stopwatch()..start();
    double downloadDataMB = 0;
    double uploadDataMB = 0;

    try {
      // Phase 1: Ping test
      onProgress?.call(SpeedTestPhase.ping, 0, null);
      final pingResult = await pingTest(
        sampleCount: pingSamples,
        onProgress: (phase, progress, speed) {
          onProgress?.call(phase, progress * 0.2, speed);
        },
      );

      if (_cancelled) {
        throw SpeedTestException('Test cancelled');
      }

      // Phase 2: Download test
      onProgress?.call(SpeedTestPhase.download, 0.2, null);
      final downloadSpeed = await downloadTest(
        duration: downloadDuration,
        onProgress: (phase, progress, speed) {
          onProgress?.call(phase, 0.2 + progress * 0.4, speed);
          if (speed != null) {
            downloadDataMB = speed * (downloadDuration.inSeconds * progress) / 8;
          }
        },
      );

      if (_cancelled) {
        throw SpeedTestException('Test cancelled');
      }

      // Phase 3: Upload test
      onProgress?.call(SpeedTestPhase.upload, 0.6, null);
      final uploadSpeed = await uploadTest(
        duration: uploadDuration,
        onProgress: (phase, progress, speed) {
          onProgress?.call(phase, 0.6 + progress * 0.4, speed);
          if (speed != null) {
            uploadDataMB = speed * (uploadDuration.inSeconds * progress) / 8;
          }
        },
      );

      overallStopwatch.stop();

      // Complete
      _currentPhase = SpeedTestPhase.complete;
      onProgress?.call(SpeedTestPhase.complete, 1.0, null);

      return SpeedTestResult(
        downloadSpeed: downloadSpeed,
        uploadSpeed: uploadSpeed,
        latency: pingResult.latency,
        jitter: pingResult.jitter,
        packetLoss: pingResult.packetLoss,
        testDuration: overallStopwatch.elapsedMilliseconds / 1000,
        dataConsumed: downloadDataMB + uploadDataMB,
      );
    } catch (e) {
      _currentPhase = SpeedTestPhase.error;
      onProgress?.call(SpeedTestPhase.error, 0, null);
      rethrow;
    } finally {
      _isRunning = false;
      _currentPhase = SpeedTestPhase.idle;
    }
  }

  /// Dispose the HTTP client
  void dispose() {
    _client.close();
  }
}

/// Result of a ping test
class PingResult {
  /// Median latency in milliseconds
  final int latency;

  /// Jitter in milliseconds
  final int jitter;

  /// Packet loss percentage (0-100)
  final double packetLoss;

  /// All latency samples
  final List<int> samples;

  const PingResult({
    required this.latency,
    required this.jitter,
    required this.packetLoss,
    required this.samples,
  });

  /// Get minimum latency
  int get minLatency => samples.reduce(min);

  /// Get maximum latency
  int get maxLatency => samples.reduce(max);

  /// Get average latency
  double get averageLatency =>
      samples.reduce((a, b) => a + b) / samples.length;
}

/// Exception for speed test errors
class SpeedTestException implements Exception {
  final String message;

  SpeedTestException(this.message);

  @override
  String toString() => 'SpeedTestException: $message';
}
