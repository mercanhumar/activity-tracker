import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import '../models/activity.dart';
import '../services/activity_repository.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class ActivityDetailScreen extends StatefulWidget {
  final String activityId;

  const ActivityDetailScreen({super.key, required this.activityId});

  @override
  State<ActivityDetailScreen> createState() => _ActivityDetailScreenState();
}

class _ActivityDetailScreenState extends State<ActivityDetailScreen> {
  bool _isLoading = true;
  Activity? _activity;
  GoogleMapController? _mapController;

  @override
  void initState() {
    super.initState();
    _loadActivity();
  }

  Future<void> _loadActivity() async {
    final activity = await ActivityRepository.instance.getActivityWithRoute(
      widget.activityId,
    );
    if (!mounted) return;
    setState(() {
      _activity = activity;
      _isLoading = false;
    });
  }

  void _fitRouteInView() {
    final activity = _activity;
    if (activity == null || activity.route.length < 2 || _mapController == null) {
      return;
    }

    final lats = activity.route.map((p) => p.lat);
    final lngs = activity.route.map((p) => p.lng);

    final bounds = LatLngBounds(
      southwest: LatLng(
        lats.reduce((a, b) => a < b ? a : b),
        lngs.reduce((a, b) => a < b ? a : b),
      ),
      northeast: LatLng(
        lats.reduce((a, b) => a > b ? a : b),
        lngs.reduce((a, b) => a > b ? a : b),
      ),
    );

    _mapController!.animateCamera(CameraUpdate.newLatLngBounds(bounds, 60));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity Detail')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _activity == null
          ? const Center(child: Text('Activity not found'))
          : _buildContent(_activity!),
    );
  }

  Widget _buildContent(Activity activity) {
    final polyline = Polyline(
      polylineId: const PolylineId('route'),
      color: AppColors.systemGreen,
      width: 4,
      points: activity.route.map((p) => LatLng(p.lat, p.lng)).toList(),
    );

    final initialTarget = activity.route.isNotEmpty
        ? LatLng(activity.route.first.lat, activity.route.first.lng)
        : const LatLng(41.0082, 28.9784);

    return Column(
      children: [
        Expanded(
          child: GoogleMap(
            initialCameraPosition: CameraPosition(
              target: initialTarget,
              zoom: 15,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
              _fitRouteInView();
            },
            polylines: {polyline},
          ),
        ),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                DateFormat.yMMMMd().add_jm().format(activity.startedAt),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              if (activity.weatherDescription != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${activity.weatherDescription}, ${activity.weatherTempC?.round()}°C',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: AppColors.labelSecondary),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _statColumn(
                    context,
                    'Distance',
                    formatDistanceKm(activity.distanceM),
                  ),
                  _statColumn(
                    context,
                    'Duration',
                    formatDuration(activity.durationS),
                  ),
                  _statColumn(
                    context,
                    'Avg Speed',
                    '${activity.avgSpeedKmh.toStringAsFixed(1)} km/h',
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _statColumn(BuildContext context, String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.systemGreen,
          ),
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
