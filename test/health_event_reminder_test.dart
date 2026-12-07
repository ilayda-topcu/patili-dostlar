import 'package:flutter_test/flutter_test.dart';
import 'package:patili_dostlar/reminder_system.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('health event reminders persist their scheduling details', () async {
    final reminder = HealthEventReminder(
      eventId: 'health:pet-a:vaccine:vaccine-1',
      petId: 'pet-a',
      category: ReminderCategory.vaccine,
      title: 'Karma aşı',
      eventDate: DateTime.utc(2027, 5, 10),
      leadDays: 1,
      permissionGranted: true,
      notificationId: 1 << 30,
      hasTime: true,
      repeatIntervalMonths: 3,
      completedOccurrenceDates: ['2027-05-10'],
    );

    await HealthEventReminderStorage.save([reminder]);
    final restored = await HealthEventReminderStorage.load();

    expect(restored, hasLength(1));
    expect(restored.single.eventId, reminder.eventId);
    expect(restored.single.category, ReminderCategory.vaccine);
    expect(restored.single.eventDate, reminder.eventDate);
    expect(restored.single.leadDays, 1);
    expect(restored.single.permissionGranted, isTrue);
    expect(restored.single.notificationId, 1 << 30);
    expect(restored.single.hasTime, isTrue);
    expect(restored.single.repeatIntervalMonths, 3);
    expect(restored.single.completedOccurrenceDates, ['2027-05-10']);
  });
}
