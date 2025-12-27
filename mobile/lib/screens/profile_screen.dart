import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/stats_card.dart';

/// Profile screen displaying user stats, achievements, personal bests, and test history
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Consumer<AppState>(
        builder: (context, appState, child) {
          final user = appState.currentUser;

          return CustomScrollView(
            slivers: [
              // App Bar with profile header
              SliverAppBar(
                expandedHeight: 200,
                pinned: true,
                backgroundColor: AppColors.background,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => Navigator.pushNamed(context, '/settings'),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: _buildProfileHeader(user, appState),
                ),
              ),
              // Stats cards
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: _buildQuickStats(appState),
                ),
              ),
              // Streak Calendar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _buildStreakSection(appState),
                ),
              ),
              // Tab bar
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                  child: _buildTabBar(),
                ),
              ),
              // Tab content
              SliverFillRemaining(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildAchievementsTab(appState),
                    _buildPersonalBestsTab(appState),
                    _buildHistoryTab(appState),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(dynamic user, AppState appState) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primary.withOpacity(0.3),
            AppColors.background,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(height: 40),
            // Avatar
            Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary,
                      width: 3,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.surface,
                    child: Text(
                      user?.initials ?? 'U',
                      style: AppTextStyles.headlineMedium.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
                // Level badge
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.warning,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Lv ${_calculateLevel(appState.totalTests)}',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              user?.name ?? 'Network Explorer',
              style: AppTextStyles.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              _getLevelTitle(_calculateLevel(appState.totalTests)),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  int _calculateLevel(int totalTests) {
    if (totalTests >= 500) return 10;
    if (totalTests >= 250) return 9;
    if (totalTests >= 150) return 8;
    if (totalTests >= 100) return 7;
    if (totalTests >= 75) return 6;
    if (totalTests >= 50) return 5;
    if (totalTests >= 30) return 4;
    if (totalTests >= 15) return 3;
    if (totalTests >= 5) return 2;
    return 1;
  }

  String _getLevelTitle(int level) {
    switch (level) {
      case 1:
        return 'Rookie Tester';
      case 2:
        return 'Network Novice';
      case 3:
        return 'Signal Seeker';
      case 4:
        return 'Dead Spot Detective';
      case 5:
        return 'Coverage Crusader';
      case 6:
        return 'Bandwidth Hunter';
      case 7:
        return 'Network Ninja';
      case 8:
        return 'Speed Specialist';
      case 9:
        return 'Dead Spot Master';
      case 10:
        return 'Network Legend';
      default:
        return 'Network Explorer';
    }
  }

  Widget _buildQuickStats(AppState appState) {
    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            icon: Icons.speed,
            value: '${appState.totalTests}',
            label: 'Tests',
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.wifi_off,
            value: '${appState.deadSpotsFound}',
            label: 'Dead Spots',
            color: AppColors.error,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            icon: Icons.emoji_events,
            value: '${_getUnlockedAchievements(appState)}',
            label: 'Badges',
            color: AppColors.warning,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(color: color),
          ),
          Text(label, style: AppTextStyles.caption),
        ],
      ),
    );
  }

  Widget _buildStreakSection(AppState appState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Testing Streak', style: AppTextStyles.titleMedium),
        const SizedBox(height: 12),
        StreakDisplay(
          currentStreak: appState.currentStreak,
          bestStreak: appState.bestStreak,
          isActive: appState.currentStreak > 0,
        ),
        const SizedBox(height: 16),
        _buildStreakCalendar(appState),
      ],
    );
  }

  Widget _buildStreakCalendar(AppState appState) {
    // Get last 4 weeks of activity
    final today = DateTime.now();
    final weeks = <List<DateTime>>[];

    for (int w = 3; w >= 0; w--) {
      final weekStart = today.subtract(Duration(days: today.weekday - 1 + (w * 7)));
      final week = List.generate(7, (d) => weekStart.add(Duration(days: d)));
      weeks.add(week);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Day labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                .map((d) => SizedBox(
                      width: 32,
                      child: Text(
                        d,
                        style: AppTextStyles.caption,
                        textAlign: TextAlign.center,
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 8),
          // Calendar grid
          ...weeks.map((week) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: week.map((date) {
                    final hasTest = _hasTestOnDate(date, appState);
                    final isToday = _isSameDay(date, today);
                    final isFuture = date.isAfter(today);

                    return Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: isFuture
                            ? Colors.transparent
                            : (hasTest
                                ? AppColors.success.withOpacity(0.8)
                                : AppColors.surface),
                        borderRadius: BorderRadius.circular(8),
                        border: isToday
                            ? Border.all(color: AppColors.primary, width: 2)
                            : null,
                      ),
                      child: Center(
                        child: Text(
                          '${date.day}',
                          style: AppTextStyles.caption.copyWith(
                            color: isFuture
                                ? AppColors.textTertiary
                                : (hasTest
                                    ? Colors.white
                                    : AppColors.textSecondary),
                            fontWeight:
                                isToday ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              )),
        ],
      ),
    );
  }

  bool _hasTestOnDate(DateTime date, AppState appState) {
    return appState.recentResults
        .any((r) => _isSameDay(r.timestamp, date));
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  Widget _buildTabBar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(12),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: AppColors.textSecondary,
        labelStyle: AppTextStyles.labelMedium,
        tabs: const [
          Tab(text: 'Achievements'),
          Tab(text: 'Personal Bests'),
          Tab(text: 'History'),
        ],
      ),
    );
  }

  Widget _buildAchievementsTab(AppState appState) {
    final achievements = _getAchievements(appState);

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: achievements.length,
      itemBuilder: (context, index) {
        final achievement = achievements[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AchievementCard(
            title: achievement['title'] as String,
            description: achievement['description'] as String,
            icon: achievement['icon'] as IconData,
            isUnlocked: achievement['unlocked'] as bool,
            progress: achievement['progress'] as double?,
          ),
        );
      },
    );
  }

  int _getUnlockedAchievements(AppState appState) {
    return _getAchievements(appState)
        .where((a) => a['unlocked'] as bool)
        .length;
  }

  List<Map<String, dynamic>> _getAchievements(AppState appState) {
    return [
      {
        'title': 'First Test',
        'description': 'Complete your first speed test',
        'icon': Icons.play_circle_fill,
        'unlocked': appState.totalTests >= 1,
        'progress': null,
      },
      {
        'title': 'Dead Spot Finder',
        'description': 'Discover your first dead spot',
        'icon': Icons.wifi_off,
        'unlocked': appState.deadSpotsFound >= 1,
        'progress': null,
      },
      {
        'title': 'Week Warrior',
        'description': 'Maintain a 7-day testing streak',
        'icon': Icons.local_fire_department,
        'unlocked': appState.bestStreak >= 7,
        'progress': appState.bestStreak < 7 ? appState.bestStreak / 7 : null,
      },
      {
        'title': 'Test Pioneer',
        'description': 'Complete 10 speed tests',
        'icon': Icons.rocket_launch,
        'unlocked': appState.totalTests >= 10,
        'progress': appState.totalTests < 10 ? appState.totalTests / 10 : null,
      },
      {
        'title': 'Speed Demon',
        'description': 'Record a download speed over 100 Mbps',
        'icon': Icons.bolt,
        'unlocked': appState.bestDownloadSpeed >= 100,
        'progress': null,
      },
      {
        'title': 'Low Ping Pro',
        'description': 'Achieve latency under 10ms',
        'icon': Icons.timer,
        'unlocked': appState.bestLatency <= 10 && appState.bestLatency > 0,
        'progress': null,
      },
      {
        'title': 'Coverage Champion',
        'description': 'Test at 25 different locations',
        'icon': Icons.location_on,
        'unlocked': appState.uniqueLocations >= 25,
        'progress': appState.uniqueLocations < 25
            ? appState.uniqueLocations / 25
            : null,
      },
      {
        'title': 'Dead Spot Hunter',
        'description': 'Find 10 dead spots',
        'icon': Icons.search,
        'unlocked': appState.deadSpotsFound >= 10,
        'progress': appState.deadSpotsFound < 10
            ? appState.deadSpotsFound / 10
            : null,
      },
      {
        'title': 'Network Master',
        'description': 'Complete 100 speed tests',
        'icon': Icons.emoji_events,
        'unlocked': appState.totalTests >= 100,
        'progress':
            appState.totalTests < 100 ? appState.totalTests / 100 : null,
      },
      {
        'title': 'Month Marathon',
        'description': 'Maintain a 30-day testing streak',
        'icon': Icons.calendar_month,
        'unlocked': appState.bestStreak >= 30,
        'progress': appState.bestStreak < 30 ? appState.bestStreak / 30 : null,
      },
    ];
  }

  Widget _buildPersonalBestsTab(AppState appState) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildPersonalBestCard(
          icon: Icons.download,
          label: 'Best Download',
          value: '${appState.bestDownloadSpeed.toStringAsFixed(1)} Mbps',
          color: AppColors.success,
        ),
        const SizedBox(height: 12),
        _buildPersonalBestCard(
          icon: Icons.upload,
          label: 'Best Upload',
          value: '${appState.bestUploadSpeed.toStringAsFixed(1)} Mbps',
          color: AppColors.primary,
        ),
        const SizedBox(height: 12),
        _buildPersonalBestCard(
          icon: Icons.speed,
          label: 'Best Latency',
          value: '${appState.bestLatency} ms',
          color: AppColors.signalGood,
        ),
        const SizedBox(height: 12),
        _buildPersonalBestCard(
          icon: Icons.local_fire_department,
          label: 'Longest Streak',
          value: '${appState.bestStreak} days',
          color: AppColors.warning,
        ),
        const SizedBox(height: 12),
        _buildPersonalBestCard(
          icon: Icons.location_on,
          label: 'Locations Tested',
          value: '${appState.uniqueLocations}',
          color: AppColors.primaryLight,
        ),
        const SizedBox(height: 24),
        Text(
          'Average Performance',
          style: AppTextStyles.titleMedium,
        ),
        const SizedBox(height: 12),
        StatsRow(
          stats: [
            StatItem(
              icon: Icons.download,
              value: '${appState.averageDownloadSpeed.toStringAsFixed(1)}',
              label: 'Avg Down',
              color: AppColors.success,
            ),
            StatItem(
              icon: Icons.upload,
              value: '${appState.averageUploadSpeed.toStringAsFixed(1)}',
              label: 'Avg Up',
              color: AppColors.primary,
            ),
            StatItem(
              icon: Icons.speed,
              value: '${appState.averageLatency}',
              label: 'Avg Ping',
              color: AppColors.signalGood,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPersonalBestCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.bodySmall),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: AppTextStyles.titleLarge.copyWith(color: color),
                ),
              ],
            ),
          ),
          Icon(
            Icons.emoji_events,
            color: AppColors.warning.withOpacity(0.5),
            size: 24,
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTab(AppState appState) {
    final results = appState.recentResults;

    if (results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 64,
              color: AppColors.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              'No test history yet',
              style: AppTextStyles.titleMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Run your first test to start building your history!',
              style: AppTextStyles.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Group by date
    final groupedResults = <String, List<dynamic>>{};
    for (final result in results) {
      final dateKey = _formatDateKey(result.timestamp);
      groupedResults.putIfAbsent(dateKey, () => []).add(result);
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: groupedResults.length,
      itemBuilder: (context, index) {
        final dateKey = groupedResults.keys.elementAt(index);
        final dayResults = groupedResults[dateKey]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dateKey,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            ...dayResults.map((result) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _buildHistoryItem(result),
                )),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  String _formatDateKey(DateTime date) {
    final today = DateTime.now();
    if (_isSameDay(date, today)) {
      return 'Today';
    } else if (_isSameDay(date, today.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    } else {
      return '${_monthName(date.month)} ${date.day}, ${date.year}';
    }
  }

  String _monthName(int month) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return months[month - 1];
  }

  Widget _buildHistoryItem(dynamic result) {
    final qualityColor = AppColors.getSignalColor(result.qualityScore);

    return Container(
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
              color: qualityColor.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              result.networkInfo.isWifi ? Icons.wifi : Icons.signal_cellular_alt,
              color: qualityColor,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  result.networkInfo.connectionName,
                  style: AppTextStyles.labelMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '↓ ${result.formattedDownloadSpeed}',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      '↑ ${result.formattedUploadSpeed}',
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      result.formattedLatency,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _formatTime(result.timestamp),
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: qualityColor.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  result.qualityLabel,
                  style: AppTextStyles.caption.copyWith(
                    color: qualityColor,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$displayHour:$minute $period';
  }
}
