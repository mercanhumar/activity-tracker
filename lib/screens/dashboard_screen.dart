import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/activity.dart';
import '../services/activity_repository.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../utils/achievements.dart';
import '../utils/formatters.dart';
import 'activity_detail_screen.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  String _firstName = '';

  ActivityAggregates _lifetime = const ActivityAggregates(
    totalDistanceM: 0,
    totalDurationS: 0,
    activityCount: 0,
  );
  ActivityAggregates _thisWeek = const ActivityAggregates(
    totalDistanceM: 0,
    totalDurationS: 0,
    activityCount: 0,
  );
  ActivityAggregates _lastWeek = const ActivityAggregates(
    totalDistanceM: 0,
    totalDurationS: 0,
    activityCount: 0,
  );
  PersonalRecords _records = const PersonalRecords(
    longestDistanceM: 0,
    bestAvgSpeedKmh: 0,
    longestDurationS: 0,
  );
  int _streakDays = 0;
  Activity? _lastActivity;
  List<Achievement> _achievements = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final uid = AuthService.instance.currentUser!.uid;
    final now = DateTime.now();

    final profile = await AuthService.instance.getUserProfileData();
    final lifetime = await ActivityRepository.instance.getAggregates(uid: uid);
    final thisWeek = await ActivityRepository.instance.getAggregatesInRange(
      uid: uid,
      from: now.subtract(const Duration(days: 7)),
    );
    final lastWeek = await ActivityRepository.instance.getAggregatesInRange(
      uid: uid,
      from: now.subtract(const Duration(days: 14)),
      until: now.subtract(const Duration(days: 7)),
    );
    final records = await ActivityRepository.instance.getPersonalRecords(
      uid: uid,
    );
    final streakDays = await ActivityRepository.instance.getCurrentStreakDays(
      uid: uid,
    );

    final activities = await ActivityRepository.instance.getAllActivities(
      uid: uid,
    );
    Activity? lastActivity;
    if (activities.isNotEmpty) {
      lastActivity = await ActivityRepository.instance.getActivityWithRoute(
        activities.first.id,
      );
    }

    if (!mounted) return;
    setState(() {
      _firstName = (profile?['firstName'] as String?) ?? '';
      _lifetime = lifetime;
      _thisWeek = thisWeek;
      _lastWeek = lastWeek;
      _records = records;
      _streakDays = streakDays;
      _lastActivity = lastActivity;
      _achievements = evaluateAchievements(
        activityCount: lifetime.activityCount,
        totalDistanceM: lifetime.totalDistanceM,
        streakDays: streakDays,
      );
      _isLoading = false;
    });
  }

  Future<void> _logout() async {
    await AuthService.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    _firstName.isNotEmpty ? 'Hi, $_firstName' : 'Hi there',
                    style: Theme.of(
                      context,
                    ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Let's get moving today",
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.labelSecondary),
                  ),
                  if (_streakDays > 0) ...[
                    const SizedBox(height: 20),
                    _buildStreakBanner(context),
                  ],
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: CupertinoIcons.location_solid,
                          accentColor: AppColors.systemBlue,
                          label: 'Distance',
                          value: formatDistanceKm(_lifetime.totalDistanceM),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: CupertinoIcons.clock_fill,
                          accentColor: AppColors.systemOrange,
                          label: 'Duration',
                          value: formatDuration(_lifetime.totalDurationS),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: CupertinoIcons.flame_fill,
                          accentColor: AppColors.systemGreen,
                          label: 'Activities',
                          value: '${_lifetime.activityCount}',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildWeeklyCard(context),
                  const SizedBox(height: 24),
                  Text(
                    'Personal Records',
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: CupertinoIcons.location_solid,
                          accentColor: AppColors.systemBlue,
                          label: 'Longest',
                          value: formatDistanceKm(_records.longestDistanceM),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: CupertinoIcons.bolt_fill,
                          accentColor: AppColors.systemPurple,
                          label: 'Best Pace',
                          value:
                              '${_records.bestAvgSpeedKmh.toStringAsFixed(1)} km/h',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatCard(
                          icon: CupertinoIcons.clock_fill,
                          accentColor: AppColors.systemOrange,
                          label: 'Longest Time',
                          value: formatDuration(_records.longestDurationS),
                        ),
                      ),
                    ],
                  ),
                  if (_lastActivity != null &&
                      _lastActivity!.route.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Last Activity',
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    _buildLastActivityCard(context),
                  ],
                  if (_achievements.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Achievements',
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    _buildAchievementsRow(context),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
    );
  }

  Widget _buildStreakBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.systemGreen.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.systemGreen.withValues(alpha: 0.4)),
        boxShadow: AppColors.cardShadow(),
      ),
      child: Row(
        children: [
          const Icon(
            CupertinoIcons.flame_fill,
            color: AppColors.systemGreen,
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            '$_streakDays day streak',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyCard(BuildContext context) {
    final diffM = _thisWeek.totalDistanceM - _lastWeek.totalDistanceM;
    final isUp = diffM >= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient(),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.cardShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'This Week',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                formatDistanceKm(_thisWeek.totalDistanceM),
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.systemGreen,
                ),
              ),
              Row(
                children: [
                  Icon(
                    isUp ? Icons.arrow_upward : Icons.arrow_downward,
                    size: 16,
                    color: isUp ? AppColors.systemGreen : Colors.redAccent,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${formatDistanceKm(diffM.abs())} vs last week',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.labelSecondary),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${_thisWeek.activityCount} ${_thisWeek.activityCount == 1 ? 'activity' : 'activities'}',
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.labelSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildLastActivityCard(BuildContext context) {
    final activity = _lastActivity!;
    final points = activity.route.map((p) => LatLng(p.lat, p.lng)).toList();
    final centerLat =
        points.map((p) => p.latitude).reduce((a, b) => a + b) / points.length;
    final centerLng =
        points.map((p) => p.longitude).reduce((a, b) => a + b) / points.length;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ActivityDetailScreen(activityId: activity.id),
        ),
      ),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: AppColors.cardGradient(),
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.cardShadow(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 140,
              child: IgnorePointer(
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: LatLng(centerLat, centerLng),
                    zoom: 14,
                  ),
                  liteModeEnabled: true,
                  zoomControlsEnabled: false,
                  polylines: {
                    Polyline(
                      polylineId: const PolylineId('preview'),
                      color: AppColors.systemGreen,
                      width: 3,
                      points: points,
                    ),
                  },
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    formatDuration(activity.durationS),
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: AppColors.labelSecondary),
                  ),
                  Text(
                    formatDistanceKm(activity.distanceM),
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.systemGreen,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAchievementsRow(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _achievements.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final achievement = _achievements[index];
          return Container(
            width: 120,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: achievement.unlocked
                  ? AppColors.systemGreen.withValues(alpha: 0.12)
                  : null,
              gradient: achievement.unlocked ? null : AppColors.cardGradient(),
              borderRadius: BorderRadius.circular(14),
              border: achievement.unlocked
                  ? Border.all(color: AppColors.systemGreen.withValues(alpha: 0.4))
                  : null,
              boxShadow: AppColors.cardShadow(),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  achievement.unlocked
                      ? CupertinoIcons.star_fill
                      : CupertinoIcons.lock,
                  color: achievement.unlocked
                      ? AppColors.systemGreen
                      : AppColors.labelSecondary,
                  size: 22,
                ),
                const SizedBox(height: 8),
                Text(
                  achievement.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: achievement.unlocked
                        ? Colors.white
                        : AppColors.labelSecondary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String label;
  final String value;

  const _StatCard({
    required this.icon,
    required this.accentColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient(),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppColors.cardShadow(),
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: accentColor),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.labelSecondary),
          ),
        ],
      ),
    );
  }
}
