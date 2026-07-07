class Achievement {
  final String title;
  final String description;
  final bool unlocked;

  const Achievement({
    required this.title,
    required this.description,
    required this.unlocked,
  });
}

List<Achievement> evaluateAchievements({
  required int activityCount,
  required double totalDistanceM,
  required int streakDays,
}) {
  final totalKm = totalDistanceM / 1000;

  return [
    Achievement(
      title: 'First Steps',
      description: 'Complete your first activity',
      unlocked: activityCount >= 1,
    ),
    Achievement(
      title: 'Getting Started',
      description: 'Complete 5 activities',
      unlocked: activityCount >= 5,
    ),
    Achievement(
      title: 'Habitual',
      description: 'Complete 10 activities',
      unlocked: activityCount >= 10,
    ),
    Achievement(
      title: '10K Club',
      description: 'Reach 10 km total distance',
      unlocked: totalKm >= 10,
    ),
    Achievement(
      title: '50K Club',
      description: 'Reach 50 km total distance',
      unlocked: totalKm >= 50,
    ),
    Achievement(
      title: 'Century',
      description: 'Reach 100 km total distance',
      unlocked: totalKm >= 100,
    ),
    Achievement(
      title: 'On a Roll',
      description: '3-day activity streak',
      unlocked: streakDays >= 3,
    ),
    Achievement(
      title: 'Unstoppable',
      description: '7-day activity streak',
      unlocked: streakDays >= 7,
    ),
  ];
}
