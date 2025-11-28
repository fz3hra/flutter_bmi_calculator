import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bmi_calculator/widgets/profile_store.dart';
import 'package:gap/gap.dart';
import 'package:flutter_bmi_calculator/ai/app_agent.dart';
import 'package:flutter_bmi_calculator/extensions.dart';
import 'package:flutter_bmi_calculator/models/user_profile.dart';
import 'package:flutter_bmi_calculator/result_screen.dart';
import 'package:flutter_bmi_calculator/home_screen.dart';
import 'package:flutter_bmi_calculator/widgets/custom_primary_button_widget.dart';
import 'package:flutter_bmi_calculator/widgets/custom_textfields_widget.dart';
import 'package:flutter_bmi_calculator/widgets/edit_profile_widge.dart';
import 'package:flutter_bmi_calculator/widgets/gettings_widget.dart';
import 'package:flutter_bmi_calculator/widgets/pointer_widget.dart';

class CalculatorScreen extends StatefulWidget {
  final Profile? initialProfile;
  const CalculatorScreen({super.key, this.initialProfile});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  late final TextEditingController weightController;
  late final TextEditingController heightController;

  late final AppAgent _agent;
  Profile _profile = Profile();

  String _aiTips = '';

  @override
  void initState() {
    super.initState();
    weightController = TextEditingController();
    heightController = TextEditingController();

    _profile = ProfileStore.read();

    if (widget.initialProfile != null) {
      // initial takes precedence for now
      _profile = widget.initialProfile!;
    }

    if (widget.initialProfile != null) {
      _profile = widget.initialProfile!;
    }

    _agent = AppAgent(
      getProfile: () => _profile,
      saveProfile: (p) async {
        setState(() => _profile = p);
        await ProfileStore.write(p);
      },
      saveGoal: (goalId, goalText) async {
        debugPrint('Saved goal: $goalId -> $goalText');
        // TODO: persist (Hive/Firestore)
      },
      savePlan: (plan) async {
        debugPrint(
          'Saved plan: ${plan.planId} with ${plan.actions.length} actions',
        );
        // TODO: persist
      },
      saveDaily:
          ({double? weightKg, int? waterMl, int? steps, int? mood1to5}) async {
            debugPrint(
              'Daily log -> weight:$weightKg water:$waterMl steps:$steps mood:$mood1to5',
            );
            // TODO: persist DailyLog
          },
      scheduleReminder: (title, body, whenIso) async {
        debugPrint('Schedule reminder: $title @ $whenIso\n$body');
        // TODO: implement with flutter_local_notifications / Cloud Functions
      },
    )..initialize();
  }

  @override
  void dispose() {
    weightController.dispose();
    heightController.dispose();
    super.dispose();
  }

  // ---------- helpers ----------

  double? _parseNum(String text) {
    if (text.trim().isEmpty) return null;
    return double.tryParse(text.replaceAll(',', '.'));
  }

  double? _calcBmi(double? weight, double? heightInput) {
    if (weight == null || heightInput == null || heightInput <= 0) return null;
    final hMeters = heightInput > 3 ? heightInput / 100 : heightInput; // cm → m
    return weight / (hMeters * hMeters);
  }

  String bmiCategoryKey(double bmi) {
    if (bmi < 18.5) return 'underweight';
    if (bmi < 25.0) return 'healthy';
    if (bmi < 30.0) return 'overweight';
    if (bmi < 35.0) return 'obesity_class_1';
    if (bmi < 40.0) return 'obesity_class_2';
    return 'obesity_class_3';
  }

  Future<void> _ensureProfileFromInputs() async {
    final w = _parseNum(weightController.text);
    final hRaw = _parseNum(heightController.text);
    if (w == null || hRaw == null || hRaw <= 0) return;
    final h = hRaw > 3 ? hRaw / 100 : hRaw;
    final bmi = w / (h * h);
    final cat = bmiCategoryKey(bmi);
    setState(() {
      _profile = _profile.copyWith(
        weightKg: w,
        heightM: h,
        bmiValue: bmi,
        bmiCategory: cat,
      );
    });

    await ProfileStore.write(_profile);
    await _agent.pushContextToAgent();
  }

  // Open the Coach panel; push context & preload tips if possible
  Future<void> _openAgentPanel() async {
    if (!mounted) return;

    // Ensure profile reflects current fields if user hasn't tapped Calculate yet
    await _ensureProfileFromInputs();

    // 1) Push latest profile so agent "knows" the user
    await _agent.pushContextToAgent();

    // 2) Preload tips if BMI exists and no tips cached
    if (_aiTips.isEmpty &&
        _profile.bmiValue != null &&
        _profile.bmiCategory != null) {
      final tips = await _agent.adviseForBmi(
        bmi: _profile.bmiValue!,
        category: _profile.bmiCategory!,
      );
      setState(() => _aiTips = tips);
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF0F1B2B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: _AgentSheet(
          initialText: _aiTips.isEmpty
              ? 'Hi! I can suggest tips, set goals, draft a weekly plan, or log your day.'
              : _aiTips,
          onSend: (msg) async {
            final reply = await _agent.talkWithAutoContext(
              msg,
            ); // <-- use the new helper
            setState(() => _aiTips = reply);
            return reply;
          },
        ),
      ),
    );
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final hasBmi = _profile.bmiValue != null && _profile.bmiCategory != null;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Color(0xFF1B98E1),
        onPressed: () {
          if (!hasBmi) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Enter weight & height and tap Calculate first.'),
              ),
            );
            return;
          }
          _openAgentPanel();
        },
        icon: const Icon(Icons.health_and_safety),
        label: const Text('Coach'),
      ),
      body: Stack(
        children: [
          SizedBox.expand(
            child: DecoratedBox(
              decoration: context.backgroundGradient,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 72,
                  horizontal: 32,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const GreetingsWidget(),
                      const Gap(24),
                      CustomTextFields(
                        keyValue: const Key('weight'),
                        controller: weightController,
                        onChanged: (_) => setState(() {}),
                        hintText: 'Weight (kg)',
                      ),
                      const Gap(24),
                      CustomTextFields(
                        keyValue: const Key('height'),
                        controller: heightController,
                        onChanged: (_) => setState(() {}),
                        hintText: 'Height (m/cm)',
                      ),
                      const Gap(32),

                      // Calculate & navigate to ResultScreen
                      CustomPrimaryButton(
                        buttonName: 'Calculate BMI',
                        onTap: () async {
                          final weight = _parseNum(weightController.text);
                          final heightIn = _parseNum(heightController.text);
                          final bmiResult = _calcBmi(weight, heightIn);

                          if (bmiResult == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Please enter a valid weight and height.',
                                ),
                              ),
                            );
                            return;
                          }

                          final heightM = (heightIn! > 3)
                              ? heightIn / 100
                              : heightIn;
                          final category = bmiCategoryKey(bmiResult);

                          setState(() {
                            _profile = _profile.copyWith(
                              weightKg: weight,
                              heightM: heightM,
                              bmiValue: bmiResult,
                              bmiCategory: category,
                            );
                          });
                          await ProfileStore.write(_profile);
                          await _agent.pushContextToAgent();

                          if (!mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ResultScreen(bmiResult: bmiResult),
                            ),
                          );
                        },
                      ),

                      const Gap(52),
                      EditProfileWidget(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const HomeScreen()),
                        ),
                        buttonName: 'Edit Profile',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            right: 16,
            bottom: 16,
            child: PointerWidget(),
          ),
        ],
      ),
    );
  }
}

// ---------- Bottom-sheet Coach widget ----------

class _AgentSheet extends StatefulWidget {
  final String initialText;
  final Future<String> Function(String) onSend;
  const _AgentSheet({required this.initialText, required this.onSend});

  @override
  State<_AgentSheet> createState() => _AgentSheetState();
}

class _AgentSheetState extends State<_AgentSheet> {
  final _chatCtrl = TextEditingController();
  String _reply = '';

  @override
  void initState() {
    super.initState();
    _reply = widget.initialText;
  }

  Future<void> _submit() async {
    final msg = _chatCtrl.text.trim();
    if (msg.isEmpty) return;
    final r = await widget.onSend(msg);
    if (!mounted) return;
    setState(() => _reply = r);
    _chatCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 4,
              width: 48,
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Your BMI Buddy',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: SingleChildScrollView(
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    _reply,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _chatCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Ask your coach…',
                      hintStyle: TextStyle(color: Colors.white70),
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _submit(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: _submit,
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
