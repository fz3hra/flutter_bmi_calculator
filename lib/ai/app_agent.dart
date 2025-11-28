import 'dart:convert';

import 'package:firebase_ai/firebase_ai.dart';
import 'package:flutter_bmi_calculator/ai/tools.dart';
import 'package:flutter_bmi_calculator/models/user_profile.dart';
import '../models/plan.dart';

typedef SaveGoal = Future<void> Function(String goalId, String goalText);
typedef SavePlan = Future<void> Function(WeeklyPlan plan);
typedef SaveDaily =
    Future<void> Function({
      double? weightKg,
      int? waterMl,
      int? steps,
      int? mood1to5,
    });
typedef SaveReminder =
    Future<void> Function(String title, String body, String whenIso);

class AppAgent {
  late final ChatSession chat;

  final Profile Function() getProfile;
  final Future<void> Function(Profile) saveProfile;
  final SaveGoal saveGoal;
  final SavePlan savePlan;
  final SaveDaily saveDaily;
  final SaveReminder scheduleReminder;

  AppAgent({
    required this.getProfile,
    required this.saveProfile,
    required this.saveGoal,
    required this.savePlan,
    required this.saveDaily,
    required this.scheduleReminder,
  });

  late final GenerativeModel _model = FirebaseAI.googleAI().generativeModel(
    model: 'gemini-2.5-flash',
    systemInstruction: Content.text('''
        You are "Your BMI Buddy"—a friendly, concise wellness coach.
        Always personalize using provided context. Avoid diagnoses/medications/calorie targets.
        When BMI very low/high, gently suggest seeing a clinician.
        Outputs must be short, practical, and culturally neutral.
    '''),
    tools: [
      Tool.functionDeclarations([
        setUserContextTool,
        storeGoalTool,
        storePlanTool,
        logDailyTool,
        scheduleReminderTool,
      ]),
    ],
  );

  void initialize() {
    chat = _model.startChat();
  }

  Future<void> pushContextToAgent() async {
    final ctx = getProfile().toJson();
    await chat.sendMessage(
      Content.text('''
        SYSTEM CONTEXT (do not ignore). Use this as the user's current profile.
        If "bmi_value" and "bmi_category" exist, DO NOT ask for height/weight again.

        ```json
        ${jsonEncode(ctx)}
        '''),
    );
  }

  Future<String> talkWithAutoContext(String userText) async {
    final ctx = jsonEncode(getProfile().toJson());
    final composite =
        '''
        Use this context to answer. If "bmi_value" and "bmi_category" exist, do NOT ask for height/weight.

        context (JSON):
        $ctx
        user: $userText
        ''';
    return await checkFunctionCalls(composite);
  }

  // Generic send that also resolves tool calls from the model
  Future<String> checkFunctionCalls(String userText) async {
    final res = await chat.sendMessage(Content.text(userText));

    // Resolve any tool calls
    for (final call in res.functionCalls) {
      switch (call.name) {
        case 'setContext':
          // Update local profile if model proposes adjustments
          final m = call.args;
          final updated = getProfile().copyWith(
            heightM: (m['height_m'] as num?)?.toDouble(),
            weightKg: (m['weight_kg'] as num?)?.toDouble(),
            ageRange: m['age_range'] as String?,
            sex: m['sex'] as String?,
            pregnant: m['pregnant'] as bool?,
            athlete: m['athlete'] as bool?,
            knownConditions: (m['known_conditions'] as List?)?.cast<String>(),
            bmiValue: (m['bmi_value'] as num?)?.toDouble(),
            bmiCategory: m['bmi_category'] as String?,
          );
          await saveProfile(updated);
          await chat.sendMessage(
            Content.functionResponse('setContext', {"ok": true}),
          );
          break;

        case 'storeGoal':
          final goalId = (call.args['goal_id'] as String?) ?? '';
          final goalTxt = (call.args['goal_text'] as String?) ?? '';
          if (goalId.isNotEmpty && goalTxt.isNotEmpty) {
            await saveGoal(goalId, goalTxt);
          }
          await chat.sendMessage(
            Content.functionResponse('storeGoal', {"ok": true}),
          );
          break;

        case 'storePlan':
          final wp = call.args['week_plan'] as Map?;
          final plan = WeeklyPlan(
            planId:
                (call.args['plan_id'] as String?) ??
                'plan_${DateTime.now().millisecondsSinceEpoch}',
            highLevelFocus: (wp?['high_level_focus'] as String?) ?? '',
            checkInDay: (wp?['check_in_day'] as String?) ?? 'Sunday',
            actions: ((wp?['actions'] as List?) ?? []).map((a) {
              final am = a as Map;
              return WeeklyPlanAction(
                title: (am['title'] as String?) ?? '',
                steps: ((am['steps'] as List?) ?? const []).cast<String>(),
                whyItHelps: (am['why_it_helps'] as String?) ?? '',
                frequencyPerWeek: ((am['frequency_per_week'] as num?) ?? 0)
                    .toInt(),
                durationMinutes: ((am['duration_minutes'] as num?) ?? 0)
                    .toInt(),
              );
            }).toList(),
          );
          await savePlan(plan);
          await chat.sendMessage(
            Content.functionResponse('storePlan', {"ok": true}),
          );
          break;

        case 'logDaily':
          await saveDaily(
            weightKg: (call.args['weightKg'] as num?)?.toDouble(),
            waterMl: call.args['waterMl'] as int?,
            steps: call.args['steps'] as int?,
            mood1to5: call.args['mood1to5'] as int?,
          );
          await chat.sendMessage(
            Content.functionResponse('logDaily', {"ok": true}),
          );
          break;

        case 'scheduleReminder':
          final title = (call.args['title'] as String?) ?? 'Reminder';
          final body = (call.args['body'] as String?) ?? '';
          final when = (call.args['when'] as String?) ?? '';
          await scheduleReminder(title, body, when);
          await chat.sendMessage(
            Content.functionResponse(
              'scheduleReminder',
              {"ok": true},
            ),
          );
          break;
      }
    }

    return (res.text ?? '').trim();
  }

  Future<String> adviseForBmi({
    required double bmi,
    required String category,
  }) async {
    await pushContextToAgent();
    final prompt =
        '''
        User BMI: ${bmi.toStringAsFixed(1)}
        Category: $category
        Return 3–5 practical, low-risk tips and then propose 1–2 concrete weekly goals.
        ''';
    return await checkFunctionCalls(prompt);
  }
}
