import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/activity.dart';
import '../theme/app_theme.dart';
import '../utils/achievements.dart';
import '../utils/formatters.dart';

class ActivitySummaryScreen extends StatelessWidget {
  final Activity activity;
  final List<Achievement> newlyUnlocked;

  const ActivitySummaryScreen({
    super.key,
    required this.activity,
    required this.newlyUnlocked,
  });

  @override
  Widget build(BuildContext context) {
    final points = activity.route.map((p) => LatLng(p.lat, p.lng)).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),
                    const Icon(
                      CupertinoIcons.checkmark_circle_fill,
                      color: AppColors.systemGreen,
                      size: 56,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Activity Complete',
                      textAlign: TextAlign.center,
                      style: Theme.of(
                        context,
                      ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 24),
                    if (points.length >= 2)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: SizedBox(
                          height: 180,
                          child: IgnorePointer(
                            child: GoogleMap(
                              initialCameraPosition: CameraPosition(
                                target: points[points.length ~/ 2],
                                zoom: 14,
                              ),
                              liteModeEnabled: true,
                              zoomControlsEnabled: false,
                              polylines: {
                                Polyline(
                                  polylineId: const PolylineId('summary'),
                                  color: AppColors.systemGreen,
                                  width: 4,
                                  points: points,
                                ),
                              },
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _stat(
                          context,
                          'Distance',
                          formatDistanceKm(activity.distanceM),
                          AppColors.systemBlue,
                        ),
                        _stat(
                          context,
                          'Duration',
                          formatDuration(activity.durationS),
                          AppColors.systemOrange,
                        ),
                        _stat(
                          context,
                          'Avg Speed',
                          '${activity.avgSpeedKmh.toStringAsFixed(1)} km/h',
                          AppColors.systemGreen,
                        ),
                      ],
                    ),
                    if (newlyUnlocked.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      Text(
                        'New Achievements!',
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 12),
                      ...newlyUnlocked.map(
                        (achievement) => Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.systemGreen.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.systemGreen.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                CupertinoIcons.star_fill,
                                color: AppColors.systemGreen,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      achievement.title,
                                      style: Theme.of(context).textTheme.bodyMedium
                                          ?.copyWith(fontWeight: FontWeight.w600),
                                    ),
                                    Text(
                                      achievement.description,
                                      style: Theme.of(context).textTheme.bodySmall
                                          ?.copyWith(color: AppColors.labelSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.labelSecondary),
        ),
      ],
    );
  }
}
