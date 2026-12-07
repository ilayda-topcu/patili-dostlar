import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:patili_dostlar/services/app_settings_storage.dart';

enum ReminderCategory {
  vaccine,
  medicine,
  vet,
  feeding,
  grooming,
  dental,
  custom,
}

enum ReminderRepeat { once, daily, weekly, monthly, custom }

enum ReminderStatus { active, completed, cancelled }

String healthEventReminderKey(
  String petId,
  String eventType,
  String recordId,
) => 'health:$petId:$eventType:$recordId';

class ReminderLeadDaysPicker extends StatelessWidget {
  final int? value;
  final ValueChanged<int?> onChanged;

  const ReminderLeadDaysPicker({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int>(
    initialValue: value ?? -1,
    decoration: const InputDecoration(labelText: 'Hatırlatma'),
    items: const [
      DropdownMenuItem(value: -1, child: Text('Hatırlatma yok')),
      DropdownMenuItem(value: 0, child: Text('Aynı gün')),
      DropdownMenuItem(value: 1, child: Text('1 gün önce')),
    ],
    onChanged: (selected) =>
        onChanged(selected == null || selected < 0 ? null : selected),
  );
}

extension ReminderCategoryUi on ReminderCategory {
  String get label {
    switch (this) {
      case ReminderCategory.vaccine:
        return 'Aşı';
      case ReminderCategory.medicine:
        return 'İlaç';
      case ReminderCategory.vet:
        return 'Veteriner randevusu';
      case ReminderCategory.feeding:
        return 'Mama ve su';
      case ReminderCategory.grooming:
        return 'Banyo ve bakım';
      case ReminderCategory.dental:
        return 'Diş ve tırnak bakımı';
      case ReminderCategory.custom:
        return 'Özel hatırlatıcı';
    }
  }

  IconData get icon {
    switch (this) {
      case ReminderCategory.vaccine:
        return Icons.vaccines_outlined;
      case ReminderCategory.medicine:
        return Icons.medication_outlined;
      case ReminderCategory.vet:
        return Icons.local_hospital_outlined;
      case ReminderCategory.feeding:
        return Icons.restaurant_outlined;
      case ReminderCategory.grooming:
        return Icons.bathtub_outlined;
      case ReminderCategory.dental:
        return Icons.content_cut_outlined;
      case ReminderCategory.custom:
        return Icons.notifications_active_outlined;
    }
  }
}

extension ReminderRepeatUi on ReminderRepeat {
  String get label {
    switch (this) {
      case ReminderRepeat.once:
        return 'Tek seferlik';
      case ReminderRepeat.daily:
        return 'Her gün';
      case ReminderRepeat.weekly:
        return 'Her hafta';
      case ReminderRepeat.monthly:
        return 'Her ay';
      case ReminderRepeat.custom:
        return 'Özel aralık';
    }
  }
}

class ReminderPet {
  final String id;
  final String name;
  final String type;
  final String? photoPath;
  final String emoji;

  const ReminderPet({
    required this.id,
    required this.name,
    required this.type,
    required this.emoji,
    this.photoPath,
  });
}

class Reminder {
  final String id;
  final String petId;
  final ReminderCategory category;
  final String title;
  final String description;
  final DateTime scheduledAt;
  final ReminderRepeat repeat;
  final int leadMinutes;
  final int customIntervalDays;
  final ReminderStatus status;
  final bool notificationsEnabled;
  final DateTime createdAt;

  const Reminder({
    required this.id,
    required this.petId,
    required this.category,
    required this.title,
    required this.description,
    required this.scheduledAt,
    required this.repeat,
    required this.leadMinutes,
    required this.customIntervalDays,
    required this.status,
    required this.notificationsEnabled,
    required this.createdAt,
  });

  Reminder copyWith({
    String? petId,
    ReminderCategory? category,
    String? title,
    String? description,
    DateTime? scheduledAt,
    ReminderRepeat? repeat,
    int? leadMinutes,
    int? customIntervalDays,
    ReminderStatus? status,
    bool? notificationsEnabled,
  }) {
    return Reminder(
      id: id,
      petId: petId ?? this.petId,
      category: category ?? this.category,
      title: title ?? this.title,
      description: description ?? this.description,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      repeat: repeat ?? this.repeat,
      leadMinutes: leadMinutes ?? this.leadMinutes,
      customIntervalDays: customIntervalDays ?? this.customIntervalDays,
      status: status ?? this.status,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'petId': petId,
    'category': category.index,
    'title': title,
    'description': description,
    'scheduledAt': scheduledAt.toIso8601String(),
    'repeat': repeat.index,
    'leadMinutes': leadMinutes,
    'customIntervalDays': customIntervalDays,
    'status': status.index,
    'notificationsEnabled': notificationsEnabled,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Reminder.fromJson(Map<String, dynamic> json) {
    return Reminder(
      id: json['id'] as String,
      petId: json['petId'] as String,
      category:
          ReminderCategory.values[(json['category'] as num?)?.toInt() ?? 6],
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      repeat: ReminderRepeat.values[(json['repeat'] as num?)?.toInt() ?? 0],
      leadMinutes: (json['leadMinutes'] as num?)?.toInt() ?? 60,
      customIntervalDays: (json['customIntervalDays'] as num?)?.toInt() ?? 7,
      status: ReminderStatus.values[(json['status'] as num?)?.toInt() ?? 0],
      notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class ReminderStorage {
  static const _key = 'patili_dostlar_reminders_v1';

  static Future<List<Reminder>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map(
          (item) => Reminder.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  static Future<void> save(List<Reminder> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(reminders.map((item) => item.toJson()).toList()),
    );
  }
}

enum HealthEventReminderResult {
  scheduled,
  permissionDenied,
  disabledBySettings,
  pastDate,
  removed,
}

class HealthEventReminder {
  final String eventId;
  final String petId;
  final ReminderCategory category;
  final String title;
  final DateTime eventDate;
  final int leadDays;
  final bool permissionGranted;
  final int? notificationId;
  final bool hasTime;
  final int repeatIntervalMonths;
  final List<String> completedOccurrenceDates;

  const HealthEventReminder({
    required this.eventId,
    required this.petId,
    required this.category,
    required this.title,
    required this.eventDate,
    required this.leadDays,
    required this.permissionGranted,
    this.notificationId,
    this.hasTime = false,
    this.repeatIntervalMonths = 0,
    this.completedOccurrenceDates = const [],
  });

  HealthEventReminder copyWith({
    bool? permissionGranted,
    int? notificationId,
    List<String>? completedOccurrenceDates,
  }) => HealthEventReminder(
    eventId: eventId,
    petId: petId,
    category: category,
    title: title,
    eventDate: eventDate,
    leadDays: leadDays,
    permissionGranted: permissionGranted ?? this.permissionGranted,
    notificationId: notificationId ?? this.notificationId,
    hasTime: hasTime,
    repeatIntervalMonths: repeatIntervalMonths,
    completedOccurrenceDates:
        completedOccurrenceDates ?? this.completedOccurrenceDates,
  );

  Map<String, dynamic> toJson() => {
    'eventId': eventId,
    'petId': petId,
    'category': category.name,
    'title': title,
    'eventDate': eventDate.toIso8601String(),
    'leadDays': leadDays,
    'permissionGranted': permissionGranted,
    'notificationId': notificationId,
    'hasTime': hasTime,
    'repeatIntervalMonths': repeatIntervalMonths,
    'completedOccurrenceDates': completedOccurrenceDates,
  };

  factory HealthEventReminder.fromJson(Map<String, dynamic> json) {
    final categoryName = json['category']?.toString();
    final rawRepeatInterval = json['repeatIntervalMonths'];
    final repeatInterval = rawRepeatInterval is num
        ? rawRepeatInterval.toInt()
        : 0;
    return HealthEventReminder(
      eventId: json['eventId'] as String,
      petId: json['petId'] as String,
      category: ReminderCategory.values.firstWhere(
        (value) => value.name == categoryName,
        orElse: () => ReminderCategory.custom,
      ),
      title: json['title'] as String,
      eventDate: DateTime.parse(json['eventDate'] as String),
      leadDays: (json['leadDays'] as num).toInt(),
      permissionGranted: json['permissionGranted'] as bool? ?? false,
      notificationId: (json['notificationId'] as num?)?.toInt(),
      hasTime: json['hasTime'] as bool? ?? false,
      repeatIntervalMonths: const [0, 1, 3, 12].contains(repeatInterval)
          ? repeatInterval
          : 0,
      completedOccurrenceDates: json['completedOccurrenceDates'] is List
          ? (json['completedOccurrenceDates'] as List)
                .map((value) => value.toString())
                .toList()
          : const [],
    );
  }
}

class HealthEventReminderStorage {
  static const _key = 'patili_health_event_reminders_v1';

  static Future<List<HealthEventReminder>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map(
          (item) => HealthEventReminder.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  static Future<void> save(List<HealthEventReminder> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(reminders.map((item) => item.toJson()).toList()),
    );
  }
}

class ReminderNotificationService {
  ReminderNotificationService._();

  static final ReminderNotificationService instance =
      ReminderNotificationService._();
  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool? _lastPermissionGranted;

  static const int _generalIdRange = 1 << 30;
  static const int _healthIdBase = 1 << 30;
  static const int _healthIdRange = 1 << 30;
  static const int _healthMaxOccurrences = 12;
  static const String _healthPayloadPrefix = 'health_event:';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'patili_dostlar_reminders',
    'Patİzi Hatırlatıcıları',
    description: 'Aşı, ilaç, mama ve bakım hatırlatmaları',
    importance: Importance.max,
  );

  Future<void> initialize({
    required void Function(String? reminderId) onTap,
  }) async {
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(
        tz.getLocation(
          tz.local.name.isNotEmpty ? tz.local.name : 'Europe/Istanbul',
        ),
      );
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    }

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const settings = InitializationSettings(android: android, iOS: ios);
    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        onTap(response.payload);
      },
    );
    _initialized = true;

    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    await rescheduleAll();
  }

  Future<bool> requestPermission() async {
    if (!_initialized) {
      _lastPermissionGranted = false;
      return false;
    }
    final android = _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      final notificationGranted = await android
          .requestNotificationsPermission();
      if (notificationGranted != true) {
        _lastPermissionGranted = false;
        return false;
      }
      final exactAlarmsGranted = await android.requestExactAlarmsPermission();
      _lastPermissionGranted = exactAlarmsGranted ?? true;
      return _lastPermissionGranted!;
    }
    final ios = _notifications
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    final granted = await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
    _lastPermissionGranted = granted ?? false;
    return _lastPermissionGranted!;
  }

  int _hashId(String value, int range) =>
      value.codeUnits.fold(0, (current, unit) => (current * 31 + unit) % range);

  Future<void> cancelReminder(Reminder reminder) async {
    final pending = await _notifications.pendingNotificationRequests();
    for (final request in pending) {
      if (request.payload == reminder.id) {
        await _notifications.cancel(id: request.id);
      }
    }
    final base = _baseId(reminder.id);
    for (var index = 0; index < 60; index++) {
      await _notifications.cancel(id: base + index);
    }
  }

  int _baseId(String reminderId) => _hashId(reminderId, _generalIdRange - 60);

  Future<void> _cancelHealthEventNotification(String eventId) async {
    if (!_initialized) return;
    final payload = '$_healthPayloadPrefix$eventId';
    final pending = await _notifications.pendingNotificationRequests();
    for (final request in pending) {
      if (request.payload == payload) {
        await _notifications.cancel(id: request.id);
      }
    }
  }

  Future<void> cancelHealthEvent(String eventId) async {
    await _cancelHealthEventNotification(eventId);
    final reminders = await HealthEventReminderStorage.load();
    await HealthEventReminderStorage.save(
      reminders.where((item) => item.eventId != eventId).toList(),
    );
  }

  Future<void> cancelHealthEventsForPet(String petId) async {
    final reminders = await HealthEventReminderStorage.load();
    final removed = reminders.where((item) => item.petId == petId);
    for (final event in removed) {
      await _cancelHealthEventNotification(event.eventId);
    }
    await HealthEventReminderStorage.save(
      reminders.where((item) => item.petId != petId).toList(),
    );
  }

  Future<HealthEventReminder?> healthEventForKey(String eventId) async {
    for (final event in await HealthEventReminderStorage.load()) {
      if (event.eventId == eventId) return event;
    }
    return null;
  }

  Future<HealthEventReminderResult> syncHealthEvent({
    required String eventId,
    required String petId,
    required ReminderCategory category,
    required String title,
    required DateTime? eventDate,
    required int? leadDays,
    required bool completed,
    bool hasTime = false,
    int repeatIntervalMonths = 0,
    List<String> completedOccurrenceDates = const [],
  }) async {
    final reminders = await HealthEventReminderStorage.load();
    final previous = reminders.where((item) => item.eventId == eventId);
    final prior = previous.isEmpty ? null : previous.first;
    await _cancelHealthEventNotification(eventId);
    final remaining = reminders
        .where((item) => item.eventId != eventId)
        .toList();

    if (eventDate == null || leadDays == null || completed) {
      await HealthEventReminderStorage.save(remaining);
      return HealthEventReminderResult.removed;
    }
    if (leadDays != 0 && leadDays != 1) {
      throw ArgumentError.value(leadDays, 'leadDays', 'Must be 0 or 1.');
    }
    if (![0, 1, 3, 12].contains(repeatIntervalMonths)) {
      throw ArgumentError.value(
        repeatIntervalMonths,
        'repeatIntervalMonths',
      );
    }

    final settings = await AppSettingsStorage.load();
    final preferenceCategory = _preferenceCategory(category);
    if (!settings.allowsReminder(preferenceCategory)) {
      final event = HealthEventReminder(
        eventId: eventId,
        petId: petId,
        category: category,
        title: title,
        eventDate: eventDate,
        leadDays: leadDays,
        permissionGranted: prior?.permissionGranted ?? false,
        notificationId: prior?.notificationId,
        hasTime: hasTime,
        repeatIntervalMonths: repeatIntervalMonths,
        completedOccurrenceDates: completedOccurrenceDates,
      );
      await HealthEventReminderStorage.save([...remaining, event]);
      return HealthEventReminderResult.disabledBySettings;
    }

    final granted = await requestPermission();
    final event = HealthEventReminder(
      eventId: eventId,
      petId: petId,
      category: category,
      title: title,
      eventDate: eventDate,
      leadDays: leadDays,
      permissionGranted: granted,
      notificationId: prior?.notificationId,
      hasTime: hasTime,
      repeatIntervalMonths: repeatIntervalMonths,
      completedOccurrenceDates: completedOccurrenceDates,
    );
    await HealthEventReminderStorage.save([...remaining, event]);
    if (!granted) return HealthEventReminderResult.permissionDenied;

    return _scheduleHealthEvent(event);
  }

  ReminderPreferenceCategory _preferenceCategory(ReminderCategory category) =>
      switch (category) {
        ReminderCategory.vaccine => ReminderPreferenceCategory.vaccine,
        ReminderCategory.vet => ReminderPreferenceCategory.veterinarian,
        ReminderCategory.medicine => ReminderPreferenceCategory.medicine,
        ReminderCategory.feeding ||
        ReminderCategory.grooming ||
        ReminderCategory.dental ||
        ReminderCategory.custom => ReminderPreferenceCategory.other,
      };

  Future<int> _healthNotificationId(HealthEventReminder event) async {
    final pending = await _notifications.pendingNotificationRequests();
    final stored = await HealthEventReminderStorage.load();
    final occupiedIds = <int>{
      ...pending.map((request) => request.id),
    };
    for (final item in stored.where(
      (item) => item.eventId != event.eventId && item.notificationId != null,
    )) {
      for (var index = 0; index < _healthMaxOccurrences; index++) {
        occupiedIds.add(item.notificationId! + index);
      }
    }
    final preferred = event.notificationId;
    if (preferred != null &&
        preferred >= _healthIdBase &&
        preferred + _healthMaxOccurrences <=
            _healthIdBase + _healthIdRange &&
        List<int>.generate(
          _healthMaxOccurrences,
          (index) => preferred + index,
        ).every((id) => !occupiedIds.contains(id))) {
      return preferred;
    }

    final start = _hashId(
      event.eventId,
      _healthIdRange - _healthMaxOccurrences,
    );
    final availableStartRange = _healthIdRange - _healthMaxOccurrences + 1;
    for (var offset = 0; offset < availableStartRange; offset++) {
      final candidate =
          _healthIdBase + ((start + offset) % availableStartRange);
      final range = List<int>.generate(
        _healthMaxOccurrences,
        (index) => candidate + index,
      );
      if (range.every((id) => !occupiedIds.contains(id))) return candidate;
    }
    throw StateError('Sağlık bildirimi için kullanılabilir kimlik kalmadı.');
  }

  DateTime _addMonths(DateTime value, int monthOffset) {
    final targetMonth = value.month - 1 + monthOffset;
    final year = value.year + targetMonth ~/ 12;
    final month = targetMonth % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(
      year,
      month,
      value.day.clamp(1, lastDay),
      value.hour,
      value.minute,
    );
  }

  String _calendarDateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<HealthEventReminderResult> _scheduleHealthEvent(
    HealthEventReminder event,
  ) async {
    if (!_initialized || !event.permissionGranted) {
      return HealthEventReminderResult.permissionDenied;
    }
    final settings = await AppSettingsStorage.load();
    if (!settings.allowsReminder(_preferenceCategory(event.category))) {
      return HealthEventReminderResult.disabledBySettings;
    }
    if (_lastPermissionGranted == false) {
      return HealthEventReminderResult.permissionDenied;
    }

    final now = DateTime.now();
    var firstOccurrence = 0;
    if (event.repeatIntervalMonths > 0) {
      while (firstOccurrence < 1200) {
        final occurrence = _addMonths(
          event.eventDate,
          firstOccurrence * event.repeatIntervalMonths,
        );
        final scheduledAt = event.hasTime
            ? occurrence
            : DateTime(
                occurrence.year,
                occurrence.month,
                occurrence.day,
                9,
              );
        if (scheduledAt.subtract(Duration(days: event.leadDays)).isAfter(now)) {
          break;
        }
        firstOccurrence++;
      }
    }

    final id = await _healthNotificationId(event);
    final petName = await _petName(event.petId);
    var scheduledCount = 0;
    final occurrenceCount = event.repeatIntervalMonths == 0
        ? 1
        : _healthMaxOccurrences;
    for (var offset = 0; offset < occurrenceCount; offset++) {
      final occurrenceIndex = firstOccurrence + offset;
      final occurrence = _addMonths(
        event.eventDate,
        occurrenceIndex * event.repeatIntervalMonths,
      );
      if (event.completedOccurrenceDates.contains(_calendarDateKey(occurrence))) {
        continue;
      }
      final scheduledAt = event.hasTime
          ? occurrence
          : DateTime(occurrence.year, occurrence.month, occurrence.day, 9);
      final notificationAt = scheduledAt.subtract(
        Duration(days: event.leadDays),
      );
      if (!notificationAt.isAfter(now)) continue;
      await _notifications.zonedSchedule(
        id: id + offset,
        title: event.title,
        body: '$petName için ${event.title.toLowerCase()} zamanı yaklaşıyor.',
        scheduledDate: tz.TZDateTime.from(notificationAt, tz.local),
        notificationDetails: _details,
        payload: '$_healthPayloadPrefix${event.eventId}',
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
      scheduledCount++;
    }
    if (scheduledCount == 0) return HealthEventReminderResult.pastDate;

    final reminders = await HealthEventReminderStorage.load();
    await HealthEventReminderStorage.save([
      for (final item in reminders)
        if (item.eventId == event.eventId)
          item.copyWith(
            notificationId: id,
            permissionGranted: event.permissionGranted,
          )
        else
          item,
    ]);
    return HealthEventReminderResult.scheduled;
  }

  NotificationDetails get _details => NotificationDetails(
    android: AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
    iOS: const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  String _notificationText(Reminder reminder, String petName) {
    switch (reminder.category) {
      case ReminderCategory.vaccine:
        return '$petName\'un aşı zamanı yaklaşıyor!';
      case ReminderCategory.medicine:
        return '$petName\'un ilaç saatini unutma!';
      case ReminderCategory.vet:
        return '$petName\'un veteriner randevusu yaklaşıyor.';
      case ReminderCategory.feeding:
        return '$petName\'un mama veya su saatini hatırlatıyoruz.';
      case ReminderCategory.grooming:
        return '$petName\'un bakım zamanı geldi.';
      case ReminderCategory.dental:
        return '$petName\'un diş veya tırnak bakımını unutma!';
      case ReminderCategory.custom:
        return '$petName için hatırlatıcın var.';
    }
  }

  Future<void> schedule(Reminder reminder, String petName) async {
    await cancelReminder(reminder);
    if (!reminder.notificationsEnabled ||
        reminder.status != ReminderStatus.active) {
      return;
    }
    final settings = await AppSettingsStorage.load();
    final preferenceCategory = _preferenceCategory(reminder.category);
    if (!settings.allowsReminder(preferenceCategory)) return;

    final base = _baseId(reminder.id);
    final notifyAt = reminder.scheduledAt.subtract(
      Duration(minutes: reminder.leadMinutes),
    );
    final title = '${reminder.category.label}: ${reminder.title}';
    final body =
        '${_notificationText(reminder, petName)} '
                '${reminder.description.trim()}'
            .trim();

    if (reminder.repeat == ReminderRepeat.once) {
      if (notifyAt.isAfter(DateTime.now())) {
        await _notifications.zonedSchedule(
          id: base,
          title: title,
          body: body,
          scheduledDate: tz.TZDateTime.from(notifyAt, tz.local),
          notificationDetails: _details,
          payload: reminder.id,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }
      return;
    }

    final first = notifyAt.isAfter(DateTime.now())
        ? notifyAt
        : tz.TZDateTime.now(tz.local).add(const Duration(minutes: 1));
    final firstTz = tz.TZDateTime.from(first, tz.local);

    if (reminder.repeat == ReminderRepeat.daily ||
        reminder.repeat == ReminderRepeat.weekly ||
        reminder.repeat == ReminderRepeat.monthly) {
      final component = reminder.repeat == ReminderRepeat.daily
          ? DateTimeComponents.time
          : reminder.repeat == ReminderRepeat.weekly
          ? DateTimeComponents.dayOfWeekAndTime
          : DateTimeComponents.dayOfMonthAndTime;
      await _notifications.zonedSchedule(
        id: base,
        title: title,
        body: body,
        scheduledDate: firstTz,
        notificationDetails: _details,
        payload: reminder.id,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: component,
      );
      return;
    }

    for (var index = 0; index < 60; index++) {
      final occurrence = tz.TZDateTime.from(
        reminder.scheduledAt
            .subtract(Duration(minutes: reminder.leadMinutes))
            .add(Duration(days: reminder.customIntervalDays * index)),
        tz.local,
      );
      if (occurrence.isBefore(tz.TZDateTime.now(tz.local))) continue;
      await _notifications.zonedSchedule(
        id: base + index,
        title: title,
        body: body,
        scheduledDate: occurrence,
        notificationDetails: _details,
        payload: reminder.id,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    }
  }

  Future<void> rescheduleAll() async {
    final reminders = await ReminderStorage.load();
    for (final reminder in reminders) {
      if (reminder.status == ReminderStatus.active &&
          reminder.notificationsEnabled) {
        final petName = await _petName(reminder.petId);
        await schedule(reminder, petName);
      } else {
        await cancelReminder(reminder);
      }
    }

    for (var event in await HealthEventReminderStorage.load()) {
      await _cancelHealthEventNotification(event.eventId);
      if (_lastPermissionGranted == false) continue;
      if (_lastPermissionGranted == true && !event.permissionGranted) {
        event = event.copyWith(permissionGranted: true);
      }
      if (!event.permissionGranted) continue;
      await _scheduleHealthEvent(event);
    }
  }

  Future<String> _petName(String petId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('patili_dostlar_pets_v1');
    if (raw == null) return 'Patili dost';
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      for (final item in list) {
        final pet = Map<String, dynamic>.from(item as Map);
        if (pet['id'] == petId) {
          return (pet['name'] ?? pet['ad'] ?? 'Patili dost').toString();
        }
      }
    } catch (_) {}
    return 'Patili dost';
  }

  Future<Reminder?> launchedReminder() async {
    final details = await _notifications.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    final payload = details.notificationResponse?.payload;
    if (payload == null) return null;
    final list = await ReminderStorage.load();
    for (final reminder in list) {
      if (reminder.id == payload) return reminder;
    }
    return null;
  }

  Future<String?> launchedNotificationPayload() async {
    final details = await _notifications.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }
}

class ReminderListScreen extends StatefulWidget {
  final List<ReminderPet> pets;
  final Color primaryColor;

  const ReminderListScreen({
    super.key,
    required this.pets,
    required this.primaryColor,
  });

  @override
  State<ReminderListScreen> createState() => _ReminderListScreenState();
}

class _ReminderListScreenState extends State<ReminderListScreen> {
  List<Reminder> _reminders = [];
  bool _loading = true;
  bool _permissionGranted = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final reminders = await ReminderStorage.load();
    if (!mounted) return;
    setState(() {
      _reminders = reminders;
      _loading = false;
    });
  }

  ReminderPet? _pet(String petId) {
    for (final pet in widget.pets) {
      if (pet.id == petId) return pet;
    }
    return null;
  }

  Future<void> _save() async {
    await ReminderStorage.save(_reminders);
    await ReminderNotificationService.instance.rescheduleAll();
  }

  Future<void> _openForm({Reminder? reminder}) async {
    if (reminder == null) {
      final granted = await ReminderNotificationService.instance
          .requestPermission();
      if (mounted) setState(() => _permissionGranted = granted);
    }
    if (!mounted) return;
    final result = await Navigator.of(context).push<Reminder>(
      MaterialPageRoute(
        builder: (_) => ReminderFormScreen(
          pets: widget.pets,
          primaryColor: widget.primaryColor,
          initial: reminder,
        ),
      ),
    );
    if (result == null) return;

    final pet = _pet(result.petId);
    setState(() {
      final index = _reminders.indexWhere((item) => item.id == result.id);
      if (index >= 0) {
        _reminders[index] = result;
      } else {
        _reminders.insert(0, result);
      }
    });
    await _save();
    await ReminderNotificationService.instance.schedule(
      result,
      pet?.name ?? 'Patili dost',
    );
  }

  Future<void> _complete(Reminder reminder) async {
    setState(() {
      final index = _reminders.indexWhere((item) => item.id == reminder.id);
      _reminders[index] = reminder.copyWith(
        status: ReminderStatus.completed,
        notificationsEnabled: false,
      );
    });
    await _save();
    await ReminderNotificationService.instance.cancelReminder(reminder);
  }

  Future<void> _cancel(Reminder reminder) async {
    setState(() {
      final index = _reminders.indexWhere((item) => item.id == reminder.id);
      _reminders[index] = reminder.copyWith(
        status: ReminderStatus.cancelled,
        notificationsEnabled: false,
      );
    });
    await _save();
    await ReminderNotificationService.instance.cancelReminder(reminder);
  }

  Future<void> _toggle(Reminder reminder, bool enabled) async {
    final updated = reminder.copyWith(notificationsEnabled: enabled);
    setState(() {
      final index = _reminders.indexWhere((item) => item.id == reminder.id);
      _reminders[index] = updated;
    });
    await _save();
    final pet = _pet(updated.petId);
    if (enabled) {
      await ReminderNotificationService.instance.schedule(
        updated,
        pet?.name ?? 'Patili dost',
      );
    } else {
      await ReminderNotificationService.instance.cancelReminder(updated);
    }
  }

  Future<void> _delete(Reminder reminder) async {
    setState(() {
      _reminders.removeWhere((item) => item.id == reminder.id);
    });
    await _save();
    await ReminderNotificationService.instance.cancelReminder(reminder);
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = <Reminder>[];
    final upcoming = <Reminder>[];
    final completed = <Reminder>[];
    final cancelled = <Reminder>[];

    for (final reminder in _reminders) {
      switch (reminder.status) {
        case ReminderStatus.completed:
          completed.add(reminder);
          break;
        case ReminderStatus.cancelled:
          cancelled.add(reminder);
          break;
        case ReminderStatus.active:
          if (_sameDay(reminder.scheduledAt, now)) {
            today.add(reminder);
          } else if (reminder.scheduledAt.isAfter(now)) {
            upcoming.add(reminder);
          } else {
            upcoming.add(reminder);
          }
          break;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFFDF6F2),
      appBar: AppBar(
        title: const Text('Hatırlatıcılarım'),
        backgroundColor: const Color(0xFFFDF6F2),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: widget.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Hatırlatıcı ekle'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
              children: [
                if (!_permissionGranted)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: .35),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          color: Colors.orange,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Bildirimler kapalı. Hatırlatmaları cihaz ayarlarından açabilirsin.',
                          ),
                        ),
                      ],
                    ),
                  ),
                _ReminderSection(
                  title: 'Bugün',
                  reminders: today,
                  pets: widget.pets,
                  primaryColor: widget.primaryColor,
                  onTap: (item) => _openDetail(item),
                  onToggle: _toggle,
                  onComplete: _complete,
                  onCancel: _cancel,
                  onEdit: (item) => _openForm(reminder: item),
                  onDelete: _delete,
                ),
                _ReminderSection(
                  title: 'Yaklaşan',
                  reminders: upcoming,
                  pets: widget.pets,
                  primaryColor: widget.primaryColor,
                  onTap: (item) => _openDetail(item),
                  onToggle: _toggle,
                  onComplete: _complete,
                  onCancel: _cancel,
                  onEdit: (item) => _openForm(reminder: item),
                  onDelete: _delete,
                ),
                _ReminderSection(
                  title: 'Tamamlanan',
                  reminders: completed,
                  pets: widget.pets,
                  primaryColor: widget.primaryColor,
                  onTap: (item) => _openDetail(item),
                  onToggle: _toggle,
                  onComplete: _complete,
                  onCancel: _cancel,
                  onEdit: (item) => _openForm(reminder: item),
                  onDelete: _delete,
                ),
                _ReminderSection(
                  title: 'İptal edilen',
                  reminders: cancelled,
                  pets: widget.pets,
                  primaryColor: widget.primaryColor,
                  onTap: (item) => _openDetail(item),
                  onToggle: _toggle,
                  onComplete: _complete,
                  onCancel: _cancel,
                  onEdit: (item) => _openForm(reminder: item),
                  onDelete: _delete,
                ),
              ],
            ),
    );
  }

  Future<void> _openDetail(Reminder reminder) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReminderDetailScreen(
          reminder: reminder,
          pet: _pet(reminder.petId),
          primaryColor: widget.primaryColor,
          onEdit: () => _openForm(reminder: reminder),
          onComplete: () => _complete(reminder),
          onCancel: () => _cancel(reminder),
          onDelete: () => _delete(reminder),
        ),
      ),
    );
  }
}

class _ReminderSection extends StatelessWidget {
  final String title;
  final List<Reminder> reminders;
  final List<ReminderPet> pets;
  final Color primaryColor;
  final ValueChanged<Reminder> onTap;
  final void Function(Reminder, bool) onToggle;
  final ValueChanged<Reminder> onComplete;
  final ValueChanged<Reminder> onCancel;
  final ValueChanged<Reminder> onEdit;
  final ValueChanged<Reminder> onDelete;

  const _ReminderSection({
    required this.title,
    required this.reminders,
    required this.pets,
    required this.primaryColor,
    required this.onTap,
    required this.onToggle,
    required this.onComplete,
    required this.onCancel,
    required this.onEdit,
    required this.onDelete,
  });

  ReminderPet? _pet(String id) {
    for (final pet in pets) {
      if (pet.id == id) return pet;
    }
    return null;
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    if (reminders.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
          child: Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        ...reminders.map((reminder) {
          final pet = _pet(reminder.petId);
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => onTap(reminder),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 27,
                      backgroundColor: primaryColor.withValues(alpha: .14),
                      backgroundImage: pet?.photoPath != null
                          ? FileImage(File(pet!.photoPath!))
                          : null,
                      child: pet?.photoPath == null
                          ? Text(
                              pet?.emoji ?? '🐾',
                              style: const TextStyle(fontSize: 26),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pet?.name ?? 'Patili dost',
                            style: TextStyle(
                              color: primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            reminder.title,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${reminder.category.label} • ${_date(reminder.scheduledAt)}',
                            style: TextStyle(
                              color: Colors.grey.shade700,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (reminder.status == ReminderStatus.active)
                      Switch(
                        value: reminder.notificationsEnabled,
                        activeColor: primaryColor,
                        onChanged: (value) => onToggle(reminder, value),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}

class ReminderFormScreen extends StatefulWidget {
  final List<ReminderPet> pets;
  final Color primaryColor;
  final Reminder? initial;

  const ReminderFormScreen({
    super.key,
    required this.pets,
    required this.primaryColor,
    this.initial,
  });

  @override
  State<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends State<ReminderFormScreen> {
  late String _petId;
  late ReminderCategory _category;
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late DateTime _scheduledAt;
  ReminderRepeat _repeat = ReminderRepeat.once;
  int _leadMinutes = 60;
  int _customDays = 7;
  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _petId =
        initial?.petId ?? (widget.pets.isNotEmpty ? widget.pets.first.id : '');
    _category = initial?.category ?? ReminderCategory.custom;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _descriptionController = TextEditingController(
      text: initial?.description ?? '',
    );
    _scheduledAt =
        initial?.scheduledAt ?? DateTime.now().add(const Duration(hours: 1));
    _repeat = initial?.repeat ?? ReminderRepeat.once;
    _leadMinutes = initial?.leadMinutes ?? 60;
    _customDays = initial?.customIntervalDays ?? 7;
    _notificationsEnabled = initial?.notificationsEnabled ?? true;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _scheduledAt,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (date != null) {
      setState(() {
        _scheduledAt = DateTime(
          date.year,
          date.month,
          date.day,
          _scheduledAt.hour,
          _scheduledAt.minute,
        );
      });
    }
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _scheduledAt.hour,
        minute: _scheduledAt.minute,
      ),
    );
    if (time != null) {
      setState(() {
        _scheduledAt = DateTime(
          _scheduledAt.year,
          _scheduledAt.month,
          _scheduledAt.day,
          time.hour,
          time.minute,
        );
      });
    }
  }

  void _save() {
    if (_petId.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Lütfen bir hayvan seçin.')));
      return;
    }
    if (_titleController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hatırlatıcı başlığı gerekli.')),
      );
      return;
    }
    final initial = widget.initial;
    final reminder = Reminder(
      id: initial?.id ?? 'reminder_${DateTime.now().microsecondsSinceEpoch}',
      petId: _petId,
      category: _category,
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      scheduledAt: _scheduledAt,
      repeat: _repeat,
      leadMinutes: _leadMinutes,
      customIntervalDays: _customDays,
      status: initial?.status ?? ReminderStatus.active,
      notificationsEnabled: _notificationsEnabled,
      createdAt: initial?.createdAt ?? DateTime.now(),
    );
    Navigator.of(context).pop(reminder);
  }

  @override
  Widget build(BuildContext context) {
    final leadOptions = <int, String>{
      0: 'Bildirim saatinde',
      15: '15 dakika önce',
      30: '30 dakika önce',
      60: '1 saat önce',
      1440: '1 gün önce',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.initial == null ? 'Yeni hatırlatıcı' : 'Hatırlatıcıyı düzenle',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          DropdownButtonFormField<String>(
            value: _petId,
            decoration: const InputDecoration(
              labelText: 'Hayvan',
              border: OutlineInputBorder(),
            ),
            items: widget.pets
                .map(
                  (pet) => DropdownMenuItem(
                    value: pet.id,
                    child: Text('${pet.emoji} ${pet.name}'),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _petId = value);
            },
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<ReminderCategory>(
            value: _category,
            decoration: const InputDecoration(
              labelText: 'Hatırlatıcı kategorisi',
              border: OutlineInputBorder(),
            ),
            items: ReminderCategory.values
                .map(
                  (category) => DropdownMenuItem(
                    value: category,
                    child: Row(
                      children: [
                        Icon(category.icon, size: 20),
                        const SizedBox(width: 8),
                        Text(category.label),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _category = value);
            },
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Hatırlatıcı başlığı',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Açıklama',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    '${_scheduledAt.day.toString().padLeft(2, '0')}.${_scheduledAt.month.toString().padLeft(2, '0')}.${_scheduledAt.year}',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickTime,
                  icon: const Icon(Icons.schedule),
                  label: Text(
                    '${_scheduledAt.hour.toString().padLeft(2, '0')}:${_scheduledAt.minute.toString().padLeft(2, '0')}',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<ReminderRepeat>(
            value: _repeat,
            decoration: const InputDecoration(
              labelText: 'Tekrarlama sıklığı',
              border: OutlineInputBorder(),
            ),
            items: ReminderRepeat.values
                .map(
                  (repeat) => DropdownMenuItem(
                    value: repeat,
                    child: Text(repeat.label),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _repeat = value);
            },
          ),
          if (_repeat == ReminderRepeat.custom) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<int>(
              value: _customDays,
              decoration: const InputDecoration(
                labelText: 'Özel aralık',
                border: OutlineInputBorder(),
              ),
              items: const [1, 2, 3, 7, 14, 30]
                  .map(
                    (days) =>
                        DropdownMenuItem(value: days, child: Text('$days gün')),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _customDays = value);
              },
            ),
          ],
          const SizedBox(height: 14),
          DropdownButtonFormField<int>(
            value: leadOptions.containsKey(_leadMinutes) ? _leadMinutes : 60,
            decoration: const InputDecoration(
              labelText: 'Bildirim gönderilme zamanı',
              border: OutlineInputBorder(),
            ),
            items: leadOptions.entries
                .map(
                  (entry) => DropdownMenuItem(
                    value: entry.key,
                    child: Text(entry.value),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _leadMinutes = value);
            },
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _notificationsEnabled,
            activeColor: widget.primaryColor,
            title: const Text('Bildirimleri aç'),
            onChanged: (value) => setState(() => _notificationsEnabled = value),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              backgroundColor: widget.primaryColor,
              minimumSize: const Size.fromHeight(52),
            ),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }
}

class ReminderDetailScreen extends StatelessWidget {
  final Reminder reminder;
  final ReminderPet? pet;
  final Color primaryColor;
  final VoidCallback onEdit;
  final VoidCallback onComplete;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  const ReminderDetailScreen({
    super.key,
    required this.reminder,
    required this.pet,
    required this.primaryColor,
    required this.onEdit,
    required this.onComplete,
    required this.onCancel,
    required this.onDelete,
  });

  String get _dateText =>
      '${reminder.scheduledAt.day.toString().padLeft(2, '0')}.${reminder.scheduledAt.month.toString().padLeft(2, '0')}.${reminder.scheduledAt.year} '
      '${reminder.scheduledAt.hour.toString().padLeft(2, '0')}:${reminder.scheduledAt.minute.toString().padLeft(2, '0')}';

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hatırlatıcı silinsin mi?'),
        content: const Text(
          'Bu hatırlatıcı ve bekleyen bildirimleri kaldırılır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      onDelete();
      if (context.mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hatırlatıcı detayı'),
        actions: [
          IconButton(
            tooltip: 'Düzenle',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 34,
                  backgroundColor: primaryColor.withValues(alpha: .14),
                  backgroundImage: pet?.photoPath != null
                      ? FileImage(File(pet!.photoPath!))
                      : null,
                  child: pet?.photoPath == null
                      ? Text(
                          pet?.emoji ?? '🐾',
                          style: const TextStyle(fontSize: 30),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        pet?.name ?? 'Patili dost',
                        style: TextStyle(
                          color: primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        reminder.title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _DetailRow(
            icon: reminder.category.icon,
            label: 'Kategori',
            value: reminder.category.label,
          ),
          _DetailRow(
            icon: Icons.event_outlined,
            label: 'Tarih ve saat',
            value: _dateText,
          ),
          _DetailRow(
            icon: Icons.repeat,
            label: 'Tekrarlama',
            value: reminder.repeat == ReminderRepeat.custom
                ? '${reminder.customIntervalDays} gün'
                : reminder.repeat.label,
          ),
          _DetailRow(
            icon: Icons.notifications_outlined,
            label: 'Bildirim',
            value: reminder.notificationsEnabled ? 'Açık' : 'Kapalı',
          ),
          if (reminder.description.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: .08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(reminder.description),
            ),
          const SizedBox(height: 18),
          if (reminder.status == ReminderStatus.active) ...[
            FilledButton.icon(
              onPressed: onComplete,
              style: FilledButton.styleFrom(
                backgroundColor: primaryColor,
                minimumSize: const Size.fromHeight(50),
              ),
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Tamamlandı olarak işaretle'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: onCancel,
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Hatırlatıcıyı iptal et'),
            ),
            const SizedBox(height: 10),
          ],
          TextButton.icon(
            onPressed: () => _confirmDelete(context),
            icon: const Icon(Icons.delete_outline, color: Colors.red),
            label: const Text(
              'Hatırlatıcıyı sil',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, size: 21),
          const SizedBox(width: 12),
          Text('$label:', style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(width: 8),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
