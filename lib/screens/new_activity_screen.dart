import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/activity.dart';
import '../models/route_point.dart';
import '../services/activity_repository.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../services/sync_service.dart';
import '../services/weather_service.dart';
import '../theme/app_theme.dart';
import '../utils/achievements.dart';
import '../utils/formatters.dart';
import '../utils/geo_utils.dart';
import 'activity_summary_screen.dart';

class NewActivityScreen extends StatefulWidget {
  const NewActivityScreen({super.key});

  @override
  State<NewActivityScreen> createState() => _NewActivityScreenState();
}

class _NewActivityScreenState extends State<NewActivityScreen> {
  GoogleMapController? _mapController;
  StreamSubscription<dynamic>? _positionSub;
  Timer? _ticker;

  bool _isTracking = false;
  bool _isPaused = false;
  bool _isSaving = false;
  DateTime? _startedAt;
  int _durationS = 0;
  double _distanceM = 0;
  double _instantSpeedKmh = 0;
  final List<RoutePoint> _routePoints = [];

  WeatherInfo? _weather;
  String? _weatherError;

  @override
  void initState() {
    super.initState();
    _loadInitialWeather();
  }

  Future<void> _loadInitialWeather() async {
    final hasPermission = await LocationService.instance.ensurePermission();
    if (!hasPermission) {
      setState(() => _weatherError = 'Location permission denied');
      return;
    }
    try {
      final position = await LocationService.instance.getCurrentPosition();
      final weather = await WeatherService.instance.getCurrentWeather(
        lat: position.latitude,
        lng: position.longitude,
      );
      if (!mounted) return;
      setState(() => _weather = weather);

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(position.latitude, position.longitude),
          17,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _weatherError = 'Could not load weather');
    }
  }

  void _startTicker() {
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _durationS++);
    });
  }

  void _startPositionStream() {
    _positionSub = LocationService.instance.watchPosition().listen((position) {
      if (position.accuracy > 25) {
        // Low-accuracy fix (e.g. indoors) - skip it so it doesn't distort the route.
        return;
      }

      final point = RoutePoint(
        lat: position.latitude,
        lng: position.longitude,
        timestamp: DateTime.now(),
      );

      setState(() {
        if (_routePoints.isNotEmpty) {
          final last = _routePoints.last;
          final segmentDistanceM = distanceBetweenMeters(
            last.lat,
            last.lng,
            point.lat,
            point.lng,
          );
          _distanceM += segmentDistanceM;

          final segmentSeconds =
              point.timestamp.difference(last.timestamp).inMilliseconds / 1000;
          if (segmentSeconds > 0) {
            _instantSpeedKmh = (segmentDistanceM / 1000) / (segmentSeconds / 3600);
          }
        }
        _routePoints.add(point);
      });

      _mapController?.animateCamera(
        CameraUpdate.newLatLng(LatLng(point.lat, point.lng)),
      );
    });
  }

  Future<void> _startActivity() async {
    final hasPermission = await LocationService.instance.ensurePermission();
    if (!hasPermission) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permission is required to start tracking.'),
          ),
        );
      }
      return;
    }

    setState(() {
      _isTracking = true;
      _isPaused = false;
      _startedAt = DateTime.now();
      _durationS = 0;
      _distanceM = 0;
      _instantSpeedKmh = 0;
      _routePoints.clear();
    });

    _startTicker();
    _startPositionStream();
  }

  Future<void> _pauseActivity() async {
    await _positionSub?.cancel();
    _ticker?.cancel();
    setState(() {
      _isPaused = true;
      _instantSpeedKmh = 0;
    });
  }

  void _resumeActivity() {
    setState(() => _isPaused = false);
    _startTicker();
    _startPositionStream();
  }

  Future<void> _finishActivity() async {
    await _positionSub?.cancel();
    _ticker?.cancel();

    if (_durationS < 5) {
      setState(() => _isTracking = false);
      if (mounted) Navigator.of(context).pop();
      return;
    }

    setState(() => _isSaving = true);

    final uid = AuthService.instance.currentUser!.uid;

    // Snapshot achievement state before this activity is recorded, so we can
    // tell afterwards which ones were *just* unlocked.
    final beforeLifetime = await ActivityRepository.instance.getAggregates(
      uid: uid,
    );
    final beforeStreak = await ActivityRepository.instance.getCurrentStreakDays(
      uid: uid,
    );
    final beforeAchievements = evaluateAchievements(
      activityCount: beforeLifetime.activityCount,
      totalDistanceM: beforeLifetime.totalDistanceM,
      streakDays: beforeStreak,
    );

    final avgSpeedKmh = _durationS > 0
        ? (_distanceM / 1000) / (_durationS / 3600)
        : 0.0;

    final activity = Activity(
      id: ActivityRepository.instance.newActivityId(),
      uid: uid,
      startedAt: _startedAt!,
      endedAt: DateTime.now(),
      distanceM: _distanceM,
      durationS: _durationS,
      avgSpeedKmh: avgSpeedKmh,
      weatherDescription: _weather?.description,
      weatherTempC: _weather?.tempC,
      route: _routePoints,
    );

    await ActivityRepository.instance.saveActivity(activity);
    unawaited(SyncService.instance.syncPendingActivities());

    final afterLifetime = await ActivityRepository.instance.getAggregates(
      uid: uid,
    );
    final afterStreak = await ActivityRepository.instance.getCurrentStreakDays(
      uid: uid,
    );
    final afterAchievements = evaluateAchievements(
      activityCount: afterLifetime.activityCount,
      totalDistanceM: afterLifetime.totalDistanceM,
      streakDays: afterStreak,
    );

    final newlyUnlocked = <Achievement>[
      for (var i = 0; i < afterAchievements.length; i++)
        if (afterAchievements[i].unlocked && !beforeAchievements[i].unlocked)
          afterAchievements[i],
    ];

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ActivitySummaryScreen(
          activity: activity,
          newlyUnlocked: newlyUnlocked,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _ticker?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final polyline = Polyline(
      polylineId: const PolylineId('route'),
      color: AppColors.systemGreen,
      width: 4,
      points: _routePoints.map((p) => LatLng(p.lat, p.lng)).toList(),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('New Activity')),
      body: Column(
        children: [
          _buildWeatherBar(),
          Expanded(
            child: GoogleMap(
              initialCameraPosition: const CameraPosition(
                target: LatLng(41.0082, 28.9784),
                zoom: 14,
              ),
              onMapCreated: (controller) => _mapController = controller,
              myLocationEnabled: true,
              myLocationButtonEnabled: true,
              polylines: {polyline},
            ),
          ),
          _buildStatsBar(),
          _buildControls(),
        ],
      ),
    );
  }

  Widget _buildWeatherBar() {
    if (_weather != null) {
      return Container(
        width: double.infinity,
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(
          '${_weather!.description}, ${_weather!.tempC.round()}°C',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      );
    }
    if (_weatherError != null) {
      return Container(
        width: double.infinity,
        color: AppColors.surface,
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Text(
          _weatherError!,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.labelSecondary),
        ),
      );
    }
    return const SizedBox(
      height: 40,
      child: Center(
        child: SizedBox(
          height: 16,
          width: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }

  Widget _buildStatsBar() {
    final avgSpeedKmh = _durationS > 0
        ? (_distanceM / 1000) / (_durationS / 3600)
        : 0.0;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _statColumn('Distance', formatDistanceKm(_distanceM)),
              _statColumn('Duration', formatDuration(_durationS)),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _statColumn('Avg Speed', '${avgSpeedKmh.toStringAsFixed(1)} km/h'),
              _statColumn(
                'Current Pace',
                '${_instantSpeedKmh.toStringAsFixed(1)} km/h',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statColumn(String label, String value) {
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

  Widget _buildControls() {
    if (!_isTracking) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: ElevatedButton(
          onPressed: _startActivity,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            backgroundColor: AppColors.systemGreen,
          ),
          child: const Text('Start'),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton(
              onPressed: _isSaving
                  ? null
                  : (_isPaused ? _resumeActivity : _pauseActivity),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: AppColors.systemOrange,
                foregroundColor: Colors.black,
              ),
              child: Text(_isPaused ? 'Resume' : 'Pause'),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: ElevatedButton(
              onPressed: _isSaving ? null : _finishActivity,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                backgroundColor: Colors.redAccent,
              ),
              child: _isSaving
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Finish'),
            ),
          ),
        ],
      ),
    );
  }
}
