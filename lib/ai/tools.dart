import 'package:firebase_ai/firebase_ai.dart';

final setUserContextTool = FunctionDeclaration(
  'setContext',
  'Provide app-computed BMI and profile so the agent can advise without asking for height/weight.',
  parameters: {
    'height_m': Schema.number(description: 'User height in meters'),
    'weight_kg': Schema.number(description: 'User weight in kilograms'),
    'age_range': Schema.string(
      description: 'e.g. "18-39", "40-64", "65+"',
    ),
    'sex': Schema.enumString(
      enumValues: ['female', 'male', 'other', 'unknown'],
      description: 'User sex',
    ),
    'pregnant': Schema.boolean(description: 'If known'),
    'athlete': Schema.boolean(description: 'If user trains heavily'),
    'known_conditions': Schema.array(
      description: 'Known conditions, if any',
      items: Schema.string(),
    ),
    'bmi_value': Schema.number(description: 'Computed BMI'),
    'bmi_category': Schema.enumString(
      enumValues: [
        'underweight',
        'healthy',
        'overweight',
        'obesity_class_1',
        'obesity_class_2',
        'obesity_class_3',
      ],
    ),
  },
);

final storeGoalTool = FunctionDeclaration(
  'storeGoal',
  'Persist a single user-selected wellness goal.',
  parameters: {
    'goal_id': Schema.string(description: 'Machine id like "walk_20_min_5x"'),
    'goal_text': Schema.string(description: 'What the user chose/typed'),
  },
);

final storePlanTool = FunctionDeclaration(
  'storePlan',
  'Persist the generated weekly plan.',
  parameters: {
    'plan_id': Schema.string(description: 'e.g., "plan_2025w45"'),
    'week_plan': Schema.object(
      properties: {
        'high_level_focus': Schema.string(),
        'actions': Schema.array(
          items: Schema.object(
            properties: {
              'title': Schema.string(),
              'steps': Schema.array(items: Schema.string()),
              'why_it_helps': Schema.string(),
              'frequency_per_week': Schema.number(),
              'duration_minutes': Schema.number(),
            },
          ),
        ),
        'check_in_day': Schema.string(),
      },
    ),
  },
);

final logDailyTool = FunctionDeclaration(
  'logDaily',
  'Log user daily report. Any subset of fields may be provided.',
  parameters: {
    'weightKg': Schema.number(),
    'waterMl': Schema.integer(),
    'steps': Schema.integer(),
    'mood1to5': Schema.integer(),
  },
);

final scheduleReminderTool = FunctionDeclaration(
  'scheduleReminder',
  'Schedule a local reminder at ISO datetime',
  parameters: {
    'title': Schema.string(),
    'body': Schema.string(),
    'when': Schema.string(), // ISO8601
  },
);
