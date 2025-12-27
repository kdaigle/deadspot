/// User statistics
class UserStats {
  /// Total number of tests performed
  final int totalTests;

  /// Number of unique venues tested
  final int uniqueVenues;

  /// Current streak of consecutive days testing
  final int currentStreak;

  /// Longest streak ever achieved
  final int longestStreak;

  /// Total dead spots discovered
  final int deadSpotsFound;

  /// Total data consumed in tests (MB)
  final double totalDataConsumed;

  /// Average quality score across all tests
  final double averageQualityScore;

  /// Date of first test
  final DateTime? firstTestDate;

  /// Date of most recent test
  final DateTime? lastTestDate;

  const UserStats({
    this.totalTests = 0,
    this.uniqueVenues = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.deadSpotsFound = 0,
    this.totalDataConsumed = 0,
    this.averageQualityScore = 0,
    this.firstTestDate,
    this.lastTestDate,
  });

  /// Create UserStats from JSON
  factory UserStats.fromJson(Map<String, dynamic> json) {
    return UserStats(
      totalTests: json['totalTests'] as int? ?? 0,
      uniqueVenues: json['uniqueVenues'] as int? ?? 0,
      currentStreak: json['currentStreak'] as int? ?? 0,
      longestStreak: json['longestStreak'] as int? ?? 0,
      deadSpotsFound: json['deadSpotsFound'] as int? ?? 0,
      totalDataConsumed: (json['totalDataConsumed'] as num?)?.toDouble() ?? 0,
      averageQualityScore:
          (json['averageQualityScore'] as num?)?.toDouble() ?? 0,
      firstTestDate: json['firstTestDate'] != null
          ? DateTime.parse(json['firstTestDate'] as String)
          : null,
      lastTestDate: json['lastTestDate'] != null
          ? DateTime.parse(json['lastTestDate'] as String)
          : null,
    );
  }

  /// Convert UserStats to JSON
  Map<String, dynamic> toJson() {
    return {
      'totalTests': totalTests,
      'uniqueVenues': uniqueVenues,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'deadSpotsFound': deadSpotsFound,
      'totalDataConsumed': totalDataConsumed,
      'averageQualityScore': averageQualityScore,
      'firstTestDate': firstTestDate?.toIso8601String(),
      'lastTestDate': lastTestDate?.toIso8601String(),
    };
  }

  /// Create a copy with updated fields
  UserStats copyWith({
    int? totalTests,
    int? uniqueVenues,
    int? currentStreak,
    int? longestStreak,
    int? deadSpotsFound,
    double? totalDataConsumed,
    double? averageQualityScore,
    DateTime? firstTestDate,
    DateTime? lastTestDate,
  }) {
    return UserStats(
      totalTests: totalTests ?? this.totalTests,
      uniqueVenues: uniqueVenues ?? this.uniqueVenues,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      deadSpotsFound: deadSpotsFound ?? this.deadSpotsFound,
      totalDataConsumed: totalDataConsumed ?? this.totalDataConsumed,
      averageQualityScore: averageQualityScore ?? this.averageQualityScore,
      firstTestDate: firstTestDate ?? this.firstTestDate,
      lastTestDate: lastTestDate ?? this.lastTestDate,
    );
  }
}

/// User personal best records
class PersonalBests {
  /// Best download speed in Mbps
  final double? downloadSpeed;

  /// Best upload speed in Mbps
  final double? uploadSpeed;

  /// Best (lowest) latency in ms
  final int? latency;

  /// Best quality score
  final int? qualityScore;

  const PersonalBests({
    this.downloadSpeed,
    this.uploadSpeed,
    this.latency,
    this.qualityScore,
  });

  /// Create PersonalBests from JSON
  factory PersonalBests.fromJson(Map<String, dynamic> json) {
    return PersonalBests(
      downloadSpeed: (json['downloadSpeed'] as num?)?.toDouble(),
      uploadSpeed: (json['uploadSpeed'] as num?)?.toDouble(),
      latency: json['latency'] as int?,
      qualityScore: json['qualityScore'] as int?,
    );
  }

  /// Convert PersonalBests to JSON
  Map<String, dynamic> toJson() {
    return {
      'downloadSpeed': downloadSpeed,
      'uploadSpeed': uploadSpeed,
      'latency': latency,
      'qualityScore': qualityScore,
    };
  }

  /// Create a copy with updated fields
  PersonalBests copyWith({
    double? downloadSpeed,
    double? uploadSpeed,
    int? latency,
    int? qualityScore,
  }) {
    return PersonalBests(
      downloadSpeed: downloadSpeed ?? this.downloadSpeed,
      uploadSpeed: uploadSpeed ?? this.uploadSpeed,
      latency: latency ?? this.latency,
      qualityScore: qualityScore ?? this.qualityScore,
    );
  }

  /// Get formatted download speed string
  String get formattedDownloadSpeed {
    if (downloadSpeed == null) return '--';
    if (downloadSpeed! >= 1000) {
      return '${(downloadSpeed! / 1000).toStringAsFixed(1)} Gbps';
    }
    return '${downloadSpeed!.toStringAsFixed(1)} Mbps';
  }

  /// Get formatted upload speed string
  String get formattedUploadSpeed {
    if (uploadSpeed == null) return '--';
    if (uploadSpeed! >= 1000) {
      return '${(uploadSpeed! / 1000).toStringAsFixed(1)} Gbps';
    }
    return '${uploadSpeed!.toStringAsFixed(1)} Mbps';
  }

  /// Get formatted latency string
  String get formattedLatency {
    if (latency == null) return '--';
    return '$latency ms';
  }
}

/// Represents a user of the Deadspot app
class User {
  /// Unique identifier for the user
  final String id;

  /// Username
  final String username;

  /// Timestamp when the user was created
  final DateTime createdAt;

  /// User statistics
  final UserStats stats;

  /// User personal best records
  final PersonalBests personalBests;

  /// User's email (optional)
  final String? email;

  /// User's display name (optional)
  final String? displayName;

  /// User's avatar URL (optional)
  final String? avatarUrl;

  /// Whether the user has verified their email
  final bool isVerified;

  /// User's preferred units (metric/imperial)
  final String preferredUnits;

  const User({
    required this.id,
    required this.username,
    required this.createdAt,
    this.stats = const UserStats(),
    this.personalBests = const PersonalBests(),
    this.email,
    this.displayName,
    this.avatarUrl,
    this.isVerified = false,
    this.preferredUnits = 'metric',
  });

  /// Create a User from JSON
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as String,
      username: json['username'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      stats: json['stats'] != null
          ? UserStats.fromJson(json['stats'] as Map<String, dynamic>)
          : const UserStats(),
      personalBests: json['personalBests'] != null
          ? PersonalBests.fromJson(json['personalBests'] as Map<String, dynamic>)
          : const PersonalBests(),
      email: json['email'] as String?,
      displayName: json['displayName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      isVerified: json['isVerified'] as bool? ?? false,
      preferredUnits: json['preferredUnits'] as String? ?? 'metric',
    );
  }

  /// Convert User to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'createdAt': createdAt.toIso8601String(),
      'stats': stats.toJson(),
      'personalBests': personalBests.toJson(),
      'email': email,
      'displayName': displayName,
      'avatarUrl': avatarUrl,
      'isVerified': isVerified,
      'preferredUnits': preferredUnits,
    };
  }

  /// Create a copy with updated fields
  User copyWith({
    String? id,
    String? username,
    DateTime? createdAt,
    UserStats? stats,
    PersonalBests? personalBests,
    String? email,
    String? displayName,
    String? avatarUrl,
    bool? isVerified,
    String? preferredUnits,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      createdAt: createdAt ?? this.createdAt,
      stats: stats ?? this.stats,
      personalBests: personalBests ?? this.personalBests,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isVerified: isVerified ?? this.isVerified,
      preferredUnits: preferredUnits ?? this.preferredUnits,
    );
  }

  /// Get display name or fallback to username
  String get name => displayName ?? username;

  /// Get initials for avatar
  String get initials {
    final name = displayName ?? username;
    final parts = name.split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'User(id: $id, username: $username, tests: ${stats.totalTests})';
  }
}
