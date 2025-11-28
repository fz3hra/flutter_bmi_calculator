import 'package:flutter/material.dart';
import 'package:flutter_bmi_calculator/widgets/profile_store.dart';
import 'package:gap/gap.dart';

import 'package:flutter_bmi_calculator/extensions.dart';
import 'package:flutter_bmi_calculator/calculator_screen.dart';
import 'package:flutter_bmi_calculator/models/user_profile.dart';
import 'package:flutter_bmi_calculator/widgets/custom_primary_button_widget.dart';
import 'package:flutter_bmi_calculator/widgets/custom_textfields_widget.dart';
import 'package:flutter_bmi_calculator/widgets/logo_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final TextEditingController nameController;
  late final TextEditingController genderController;
  late final TextEditingController
  dobController; // e.g. 2001-03-21 or 21/03/2001
  late final TextEditingController sexController; // female/male/other/unknown
  late final TextEditingController pregnantController; // yes/no
  late final TextEditingController athleteController; // yes/no
  late final TextEditingController knownController; // comma-separated

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
    genderController = TextEditingController();
    dobController = TextEditingController();
    sexController = TextEditingController();
    pregnantController = TextEditingController();
    athleteController = TextEditingController();
    knownController = TextEditingController();
  }

  @override
  void dispose() {
    nameController.dispose();
    genderController.dispose();
    dobController.dispose();
    sexController.dispose();
    pregnantController.dispose();
    athleteController.dispose();
    knownController.dispose();
    super.dispose();
  }

  // ---- helpers -------------------------------------------------------------

  String _ageRangeFromDob(String dobText) {
    try {
      DateTime d;
      if (dobText.contains('-')) {
        // yyyy-mm-dd
        d = DateTime.parse(dobText);
      } else if (dobText.contains('/')) {
        // dd/mm/yyyy
        final p = dobText.split('/').map((e) => e.trim()).toList();
        if (p.length != 3) return '18-39';
        d = DateTime(int.parse(p[2]), int.parse(p[1]), int.parse(p[0]));
      } else {
        return '18-39';
      }
      final years = DateTime.now().difference(d).inDays ~/ 365;
      if (years < 18) return '18-39'; // keep app-safe
      if (years < 40) return '18-39';
      if (years < 65) return '40-64';
      return '65+';
    } catch (_) {
      return '18-39';
    }
  }

  String _sexFrom(String text) {
    final t = text.trim().toLowerCase();
    if (t.startsWith('f')) return 'female';
    if (t.startsWith('m')) return 'male';
    if (t.isEmpty) return 'unknown';
    const allowed = ['female', 'male', 'other', 'unknown'];
    return allowed.contains(t) ? t : 'other';
  }

  bool _yesNo(String text) {
    final t = text.trim().toLowerCase();
    return t == 'y' || t == 'yes' || t == 'true' || t == '1';
  }

  List<String> _splitKnownConditions(String text) {
    return text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  void _continueToCalculator() async {
    final sexText = sexController.text.isNotEmpty
        ? sexController.text
        : genderController.text;

    var profile = Profile(
      // add name if your Profile supports it (else ignore)
      ageRange: _ageRangeFromDob(dobController.text),
      sex: _sexFrom(sexText),
      pregnant: _yesNo(pregnantController.text),
      athlete: _yesNo(athleteController.text),
      knownConditions: _splitKnownConditions(knownController.text),
      // bmiValue, bmiCategory, height/weight will be filled in CalculatorScreen
    );

    if (profile.sex != 'female' && profile.pregnant == true) {
      profile = profile.copyWith(pregnant: false);
    }

    await ProfileStore.write(profile);

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CalculatorScreen(initialProfile: profile),
      ),
    );
  }

  // -------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    void onAnyFieldChanged(String _) => setState(() {});

    return Scaffold(
      body: SizedBox(
        width: MediaQuery.sizeOf(context).width,
        height: MediaQuery.sizeOf(context).height,
        child: DecoratedBox(
          decoration: context.backgroundGradient,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 72, horizontal: 32),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const LogoWidget(),
                  const Gap(46),

                  // Name (optional – keep if you want to greet the user later)
                  CustomTextFields(
                    keyValue: const Key('name'),
                    controller: nameController,
                    onChanged: onAnyFieldChanged,
                    hintText: 'Name (optional)',
                  ),
                  const Gap(24),

                  // "Gender" (free text) – we’ll still prefer 'Sex' field for the agent
                  CustomTextFields(
                    keyValue: const Key('gender'),
                    controller: genderController,
                    onChanged: onAnyFieldChanged,
                    hintText: 'Gender (e.g., Female/Male/Other)',
                  ),
                  const Gap(24),

                  // Date of Birth
                  CustomTextFields(
                    keyValue: const Key('dob'),
                    controller: dobController,
                    onChanged: onAnyFieldChanged,
                    hintText: 'Date of Birth (yyyy-mm-dd or dd/mm/yyyy)',
                  ),
                  const Gap(24),

                  // Pregnant
                  CustomTextFields(
                    keyValue: const Key('pregnant'),
                    controller: pregnantController,
                    onChanged: onAnyFieldChanged,
                    hintText: 'Pregnant (yes/no)',
                  ),
                  const Gap(24),

                  // Athlete
                  CustomTextFields(
                    keyValue: const Key('athlete'),
                    controller: athleteController,
                    onChanged: onAnyFieldChanged,
                    hintText: 'Athlete (yes/no)',
                  ),
                  const Gap(24),

                  // Known Conditions
                  CustomTextFields(
                    keyValue: const Key('knownConditions'),
                    controller: knownController,
                    onChanged: onAnyFieldChanged,
                    hintText: 'Known Conditions (comma-separated)',
                  ),
                  const Gap(32),

                  CustomPrimaryButton(
                    onTap: _continueToCalculator,
                    buttonName: 'Continue',
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
