import 'package:flutter_bmi_calculator/models/user_profile.dart';
import 'package:hive/hive.dart';

class ProfileStore {
  static Box get _box => Hive.box('profile'); // open in main()

  static Profile read() {
    final raw = _box.get('profile');
    if (raw is Map) {
      return Profile.fromJson(Map<String, dynamic>.from(raw));
    }
    return const Profile();
  }

  static Future<void> write(Profile p) async {
    await _box.put('profile', p.toJson()); // Map<String, dynamic>
  }
}
