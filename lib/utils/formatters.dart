String formatDistanceKm(double meters) {
  final km = meters / 1000;
  return '${km.toStringAsFixed(km < 10 ? 2 : 1)} km';
}

String formatDuration(int totalSeconds) {
  final duration = Duration(seconds: totalSeconds);
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours > 0) {
    return '${hours}h ${minutes}m';
  }
  if (minutes > 0) {
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes}m ${seconds}s';
  }
  return '${duration.inSeconds}s';
}