import 'route_point.dart';

class Activity {
  final String id;
  final String uid;
  final DateTime startedAt;
  final DateTime? endedAt;
  final double distanceM;
  final int durationS;
  final double avgSpeedKmh;
  final String? weatherDescription;
  final double? weatherTempC;
  final bool synced;
  final List<RoutePoint> route;

  const Activity({
    required this.id,
    required this.uid,
    required this.startedAt,
    this.endedAt,
    required this.distanceM,
    required this.durationS,
    required this.avgSpeedKmh,
    this.weatherDescription,
    this.weatherTempC,
    this.synced = false,
    this.route = const [],
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'uid': uid,
    'started_at': startedAt.millisecondsSinceEpoch,
    'ended_at': endedAt?.millisecondsSinceEpoch,
    'distance_m': distanceM,
    'duration_s': durationS,
    'avg_speed_kmh': avgSpeedKmh,
    'weather_desc': weatherDescription,
    'weather_temp': weatherTempC,
    'synced': synced ? 1 : 0,
  };

  factory Activity.fromMap(Map<String, dynamic> map) => Activity(
    id: map['id'] as String,
    uid: map['uid'] as String,
    startedAt: DateTime.fromMillisecondsSinceEpoch(map['started_at'] as int),
    endedAt: map['ended_at'] != null
        ? DateTime.fromMillisecondsSinceEpoch(map['ended_at'] as int)
        : null,
    distanceM: (map['distance_m'] as num).toDouble(),
    durationS: map['duration_s'] as int,
    avgSpeedKmh: (map['avg_speed_kmh'] as num).toDouble(),
    weatherDescription: map['weather_desc'] as String?,
    weatherTempC: (map['weather_temp'] as num?)?.toDouble(),
    synced: (map['synced'] as int) == 1,
  );

  Activity copyWith({List<RoutePoint>? route}) => Activity(
    id: id,
    uid: uid,
    startedAt: startedAt,
    endedAt: endedAt,
    distanceM: distanceM,
    durationS: durationS,
    avgSpeedKmh: avgSpeedKmh,
    weatherDescription: weatherDescription,
    weatherTempC: weatherTempC,
    synced: synced,
    route: route ?? this.route,
  );
}
