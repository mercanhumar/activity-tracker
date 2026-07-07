class RoutePoint {
  final double lat;
  final double lng;
  final DateTime timestamp;

  const RoutePoint({
    required this.lat,
    required this.lng,
    required this.timestamp,
  });

  Map<String, dynamic> toMap(String activityId) => {
    'activity_id': activityId,
    'lat': lat,
    'lng': lng,
    'ts': timestamp.millisecondsSinceEpoch,
  };

  factory RoutePoint.fromMap(Map<String, dynamic> map) => RoutePoint(
    lat: map['lat'] as double,
    lng: map['lng'] as double,
    timestamp: DateTime.fromMillisecondsSinceEpoch(map['ts'] as int),
  );

  Map<String, dynamic> toFirestoreMap() => {
    'lat': lat,
    'lng': lng,
    'ts': timestamp.millisecondsSinceEpoch,
  };
}
