import 'package:shared_preferences/shared_preferences.dart';

enum ReminderPreferenceCategory { vaccine, medicine, veterinarian, other }

class AppSettings {
  final bool darkMode;
  final bool notificationsEnabled;
  final bool vaccineRemindersEnabled;
  final bool medicineRemindersEnabled;
  final bool veterinarianRemindersEnabled;
  final bool otherRemindersEnabled;

  const AppSettings({
    this.darkMode = false,
    this.notificationsEnabled = true,
    this.vaccineRemindersEnabled = true,
    this.medicineRemindersEnabled = true,
    this.veterinarianRemindersEnabled = true,
    this.otherRemindersEnabled = true,
  });

  bool allowsReminder(ReminderPreferenceCategory category) {
    if (!notificationsEnabled) return false;
    switch (category) {
      case ReminderPreferenceCategory.vaccine:
        return vaccineRemindersEnabled;
      case ReminderPreferenceCategory.medicine:
        return medicineRemindersEnabled;
      case ReminderPreferenceCategory.veterinarian:
        return veterinarianRemindersEnabled;
      case ReminderPreferenceCategory.other:
        return otherRemindersEnabled;
    }
  }

  AppSettings copyWith({
    bool? darkMode,
    bool? notificationsEnabled,
    bool? vaccineRemindersEnabled,
    bool? medicineRemindersEnabled,
    bool? veterinarianRemindersEnabled,
    bool? otherRemindersEnabled,
  }) {
    return AppSettings(
      darkMode: darkMode ?? this.darkMode,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      vaccineRemindersEnabled:
          vaccineRemindersEnabled ?? this.vaccineRemindersEnabled,
      medicineRemindersEnabled:
          medicineRemindersEnabled ?? this.medicineRemindersEnabled,
      veterinarianRemindersEnabled:
          veterinarianRemindersEnabled ?? this.veterinarianRemindersEnabled,
      otherRemindersEnabled:
          otherRemindersEnabled ?? this.otherRemindersEnabled,
    );
  }
}

class AppSettingsStorage {
  const AppSettingsStorage._();

  static const _darkModeKey = 'patili_dostlar_setting_dark_mode_v1';
  static const _notificationsKey = 'patili_dostlar_setting_notifications_v1';
  static const _vaccineKey = 'patili_dostlar_setting_vaccine_reminders_v1';
  static const _medicineKey = 'patili_dostlar_setting_medicine_reminders_v1';
  static const _veterinarianKey =
      'patili_dostlar_setting_veterinarian_reminders_v1';
  static const _otherKey = 'patili_dostlar_setting_other_reminders_v1';

  static Future<AppSettings> load() async {
    final preferences = await SharedPreferences.getInstance();
    return AppSettings(
      darkMode: preferences.getBool(_darkModeKey) ?? false,
      notificationsEnabled: preferences.getBool(_notificationsKey) ?? true,
      vaccineRemindersEnabled: preferences.getBool(_vaccineKey) ?? true,
      medicineRemindersEnabled: preferences.getBool(_medicineKey) ?? true,
      veterinarianRemindersEnabled:
          preferences.getBool(_veterinarianKey) ?? true,
      otherRemindersEnabled: preferences.getBool(_otherKey) ?? true,
    );
  }

  static Future<void> save(AppSettings settings) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool(_darkModeKey, settings.darkMode);
    await preferences.setBool(_notificationsKey, settings.notificationsEnabled);
    await preferences.setBool(_vaccineKey, settings.vaccineRemindersEnabled);
    await preferences.setBool(_medicineKey, settings.medicineRemindersEnabled);
    await preferences.setBool(
      _veterinarianKey,
      settings.veterinarianRemindersEnabled,
    );
    await preferences.setBool(_otherKey, settings.otherRemindersEnabled);
  }
}
