class WeeklyPlanAction {
  final String title;
  final List<String> steps;
  final String whyItHelps;
  final int frequencyPerWeek;
  final int durationMinutes;
  WeeklyPlanAction({
    required this.title,
    required this.steps,
    required this.whyItHelps,
    required this.frequencyPerWeek,
    required this.durationMinutes,
  });
}

class WeeklyPlan {
  final String planId; // e.g., "plan_2025w45"
  final String highLevelFocus;
  final List<WeeklyPlanAction> actions;
  final String checkInDay; // e.g., "Sunday"
  WeeklyPlan({
    required this.planId,
    required this.highLevelFocus,
    required this.actions,
    required this.checkInDay,
  });
}
