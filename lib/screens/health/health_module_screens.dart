import 'package:flutter/material.dart';

import '../../main.dart';
import '../../models/health/examination_record.dart';
import '../../models/health/health_expense_record.dart';
import '../../models/health/health_measurement.dart';
import '../../models/health/medicine_record.dart';
import '../../models/health/parasite_record.dart';
import '../../models/health/symptom_log_record.dart';
import '../../models/health/veterinarian_card.dart';
import '../../models/health/vaccine_record.dart';
import '../../reminder_system.dart';
import '../../services/health_storage_service.dart';
import 'health_documents_screen.dart';

enum HealthModule {
  vaccines,
  examinations,
  documents,
  appointments,
  medicines,
  statistics,
  parasites,
  expenses,
  symptoms,
  veterinarian,
}

class HealthModuleScreen extends StatefulWidget {
  final Pet pet;
  final HealthModule module;
  final FurColorTheme theme;
  final String? initialEditRecordId;

  const HealthModuleScreen({
    super.key,
    required this.pet,
    required this.module,
    required this.theme,
    this.initialEditRecordId,
  });

  @override
  State<HealthModuleScreen> createState() => _HealthModuleScreenState();
}

class _HealthModuleScreenState extends State<HealthModuleScreen> {
  HealthData _data = HealthData.empty();
  PetCareData _careData = PetCareData.empty();
  bool _loading = true;
  bool _initialEditHandled = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final health = await HealthStorageService.loadForPet(widget.pet.id);
    final care = await PetCareStorage.loadForPet(widget.pet.id);
    if (!mounted) return;
    setState(() {
      _data = health;
      _careData = care;
      _loading = false;
    });
    if (!_initialEditHandled && widget.initialEditRecordId != null) {
      _initialEditHandled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _editInitialRecord(widget.initialEditRecordId!);
      });
    }
  }

  Future<void> _editInitialRecord(String recordId) async {
    switch (widget.module) {
      case HealthModule.vaccines:
        for (final record in _data.vaccines) {
          if (record.id == recordId) {
            await _showVaccineDialog(existing: record);
            return;
          }
        }
      case HealthModule.examinations:
        for (final record in _data.examinations) {
          if (record.id == recordId) {
            await _showExaminationDialog(existing: record);
            return;
          }
        }
      case HealthModule.appointments:
        for (final record in _data.examinations) {
          if (record.id == recordId) {
            await _showExaminationOrAppointmentDialog(
              true,
              existing: record,
            );
            return;
          }
        }
        for (final record in _careData.kontroller) {
          if (record.id == recordId) {
            await _showLegacyControlDialog(record);
            return;
          }
        }
      case HealthModule.medicines:
        for (final record in _data.medicines) {
          if (record.id == recordId) {
            await _showMedicineDialog(existing: record);
            return;
          }
        }
      case HealthModule.statistics:
        for (final record in _data.measurements) {
          if (record.id == recordId) {
            await _showWeightDialog(existing: record);
            return;
          }
        }
      case HealthModule.parasites:
        for (final record in _data.parasites) {
          if (record.id == recordId) {
            await _showParasiteDialog(existing: record);
            return;
          }
        }
      case HealthModule.symptoms:
        for (final record in _data.symptomLogs) {
          if (record.id == recordId) {
            await _showSymptomDialog(existing: record);
            return;
          }
        }
      case HealthModule.documents:
      case HealthModule.expenses:
      case HealthModule.veterinarian:
        return;
    }
  }

  String get _title {
    switch (widget.module) {
      case HealthModule.vaccines:
        return 'Aşı Takvimi';
      case HealthModule.examinations:
        return 'Veteriner Geçmişi';
      case HealthModule.documents:
        return 'Sağlık Belgeleri';
      case HealthModule.appointments:
        return 'Randevular';
      case HealthModule.medicines:
        return 'İlaç Takibi';
      case HealthModule.statistics:
        return 'Kilo ve Sağlık İstatistikleri';
      case HealthModule.parasites:
        return 'Parazit Takibi';
      case HealthModule.expenses:
        return 'Sağlık Harcamaları';
      case HealthModule.symptoms:
        return 'Belirti ve Not Günlüğü';
      case HealthModule.veterinarian:
        return 'Veteriner Kartı';
    }
  }

  bool get _canAdd => true;

  void _showInputError(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  bool _sameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  Future<void> _syncHealthReminder({
    required String eventId,
    required ReminderCategory category,
    required String title,
    required DateTime? eventDate,
    required int? leadDays,
    required bool completed,
    bool hasTime = false,
    int repeatIntervalMonths = 0,
    List<String> completedOccurrenceDates = const [],
  }) async {
    final result = await ReminderNotificationService.instance.syncHealthEvent(
      eventId: eventId,
      petId: widget.pet.id,
      category: category,
      title: title,
      eventDate: eventDate,
      leadDays: leadDays,
      completed: completed,
      hasTime: hasTime,
      repeatIntervalMonths: repeatIntervalMonths,
      completedOccurrenceDates: completedOccurrenceDates,
    );
    switch (result) {
      case HealthEventReminderResult.permissionDenied:
        _showInputError(
          'Bildirim izni kapalı. Etkinlik kaydedildi; izin verdiğinde hatırlatıcı kurabilirsin.',
        );
      case HealthEventReminderResult.disabledBySettings:
        _showInputError('Bildirim ayarları kapalı. Etkinlik kaydedildi.');
      case HealthEventReminderResult.pastDate:
        _showInputError('Hatırlatma saati geçtiği için bildirim planlanamadı.');
      case HealthEventReminderResult.scheduled:
      case HealthEventReminderResult.removed:
        break;
    }
  }

  void _disposeControllers(List<TextEditingController> controllers) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in controllers) {
        controller.dispose();
      }
    });
  }

  Future<void> _confirmDelete(
    String title,
    Future<void> Function() delete,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Kaydı sil'),
        content: Text('$title kaydını silmek istiyor musunuz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await delete();
      await _load();
    }
  }

  Future<void> _addRecord() async {
    switch (widget.module) {
      case HealthModule.vaccines:
        await _showVaccineDialog();
      case HealthModule.examinations:
        await _showExaminationDialog();
      case HealthModule.appointments:
        await _showAppointmentDialog();
      case HealthModule.medicines:
        await _showMedicineDialog();
      case HealthModule.statistics:
        await _showWeightDialog();
      case HealthModule.documents:
        await _showDiseaseDialog();
      case HealthModule.parasites:
        await _showParasiteDialog();
      case HealthModule.expenses:
        await _showExpenseDialog();
      case HealthModule.symptoms:
        await _showSymptomDialog();
      case HealthModule.veterinarian:
        await _showVeterinarianCardDialog();
    }
  }

  Future<void> _showVaccineDialog({VaccineRecord? existing}) async {
    final nameController = TextEditingController(
      text: existing?.vaccineName ?? '',
    );
    final veterinarianController = TextEditingController(
      text: existing?.veterinarian ?? '',
    );
    final clinicController = TextEditingController(
      text: existing?.clinicName ?? '',
    );
    final notesController = TextEditingController(text: existing?.notes ?? '');
    var vaccineDate = existing?.vaccineDate ?? DateTime.now();
    DateTime? nextDueDate = existing?.nextDueDate;
    var completed = existing?.status == VaccineStatus.completed;
    var reminderLeadDays = existing?.reminderLeadDays;
    var calendarEventCompleted = existing?.calendarEventCompleted ?? false;
    final previousEventDate = existing == null
        ? null
        : existing.nextDueDate ??
              (existing.status == VaccineStatus.completed
                  ? null
                  : existing.vaccineDate);
    final now = DateTime.now();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Aşı kaydı ekle' : 'Aşı kaydını düzenle',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Aşı adı'),
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: completed,
                  title: const Text('Aşı tamamlandı'),
                  onChanged: (value) => setDialogState(() {
                    completed = value ?? false;
                  }),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aşı tarihi'),
                  subtitle: Text(_formatDate(vaccineDate)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: vaccineDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2040),
                    );
                    if (date != null) {
                      setDialogState(() => vaccineDate = date);
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sonraki tarih'),
                  subtitle: Text(
                    nextDueDate == null
                        ? 'Seçilmedi'
                        : _formatDate(nextDueDate!),
                  ),
                  trailing: const Icon(Icons.event),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          nextDueDate ?? now.add(const Duration(days: 30)),
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2040),
                    );
                    if (date != null) {
                      setDialogState(() => nextDueDate = date);
                    }
                  },
                ),
                ReminderLeadDaysPicker(
                  value: reminderLeadDays,
                  onChanged: (value) =>
                      setDialogState(() => reminderLeadDays = value),
                ),
                TextField(
                  controller: veterinarianController,
                  decoration: const InputDecoration(labelText: 'Veteriner'),
                ),
                TextField(
                  controller: clinicController,
                  decoration: const InputDecoration(labelText: 'Klinik'),
                ),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Not'),
                  maxLines: 2,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    if (result != true) {
      _disposeControllers([
        nameController,
        veterinarianController,
        clinicController,
        notesController,
      ]);
      return;
    }
    final name = nameController.text.trim();
    if (name.isEmpty) {
      _showInputError('Aşı adı boş bırakılamaz.');
      _disposeControllers([
        nameController,
        veterinarianController,
        clinicController,
        notesController,
      ]);
      return;
    }
    final eventDate = nextDueDate ?? (completed ? null : vaccineDate);
    final eventDateChanged = previousEventDate == null
        ? eventDate != null
        : eventDate == null || !_sameDay(previousEventDate, eventDate);
    if (eventDateChanged) calendarEventCompleted = false;
    final recordId = existing?.id.isNotEmpty == true
        ? existing!.id
        : 'vaccine_${now.microsecondsSinceEpoch}';
    final record = VaccineRecord(
      id: recordId,
      petId: widget.pet.id,
      vaccineName: name,
      vaccineDate: vaccineDate,
      nextDueDate: nextDueDate,
      veterinarian: veterinarianController.text.trim(),
      clinicName: clinicController.text.trim(),
      notes: notesController.text.trim(),
      status: completed
          ? VaccineStatus.completed
          : (nextDueDate != null &&
                    nextDueDate!.isBefore(
                      DateTime(now.year, now.month, now.day),
                    )
                ? VaccineStatus.overdue
                : VaccineStatus.scheduled),
      reminderLeadDays: reminderLeadDays,
      calendarEventCompleted: calendarEventCompleted,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    if (existing == null) {
      await HealthStorageService.addVaccine(widget.pet.id, record);
    } else {
      await HealthStorageService.updateVaccine(widget.pet.id, record);
    }
    await _syncLegacyVaccineRecord(record);
    await _syncHealthReminder(
      eventId: healthEventReminderKey(widget.pet.id, 'vaccine', record.id),
      category: ReminderCategory.vaccine,
      title: record.vaccineName,
      eventDate: eventDate,
      leadDays: reminderLeadDays,
      completed: calendarEventCompleted,
    );
    await _load();
    _disposeControllers([
      nameController,
      veterinarianController,
      clinicController,
      notesController,
    ]);
  }

  Future<void> _showMedicineDialog({MedicineRecord? existing}) async {
    final nameController = TextEditingController(
      text: existing?.medicineName ?? '',
    );
    final dosageController = TextEditingController(
      text: existing?.dosage ?? '',
    );
    final frequencyController = TextEditingController(
      text: existing?.frequency ?? '',
    );
    final veterinarianController = TextEditingController(
      text: existing?.veterinarian ?? '',
    );
    final instructionsController = TextEditingController(
      text: existing?.usageInstructions ?? '',
    );
    final notesController = TextEditingController(text: existing?.notes ?? '');
    var startDate = existing?.startDate ?? DateTime.now();
    DateTime? endDate = existing?.endDate;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'İlaç kaydı ekle' : 'İlaç kaydını düzenle',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'İlaç adı'),
                ),
                TextField(
                  controller: dosageController,
                  decoration: const InputDecoration(labelText: 'Doz / miktar'),
                ),
                TextField(
                  controller: frequencyController,
                  decoration: const InputDecoration(
                    labelText: 'Kullanım sıklığı',
                  ),
                ),
                TextField(
                  controller: veterinarianController,
                  decoration: const InputDecoration(labelText: 'Veteriner'),
                ),
                TextField(
                  controller: instructionsController,
                  decoration: const InputDecoration(
                    labelText: 'Veteriner kullanım talimatı',
                  ),
                  maxLines: 2,
                ),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Not'),
                  maxLines: 2,
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Başlangıç'),
                  subtitle: Text(_formatDate(startDate)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: startDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2040),
                    );
                    if (date != null) {
                      setDialogState(() => startDate = date);
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Bitiş'),
                  subtitle: Text(
                    endDate == null ? 'Seçilmedi' : _formatDate(endDate!),
                  ),
                  trailing: const Icon(Icons.event),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: endDate ?? startDate,
                      firstDate: startDate,
                      lastDate: DateTime(2040),
                    );
                    if (date != null) {
                      setDialogState(() => endDate = date);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final name = nameController.text.trim();
      if (name.isNotEmpty) {
        final now = DateTime.now();
        final record = MedicineRecord(
          id: existing?.id ?? '',
          petId: widget.pet.id,
          medicineName: name,
          dosage: dosageController.text.trim(),
          frequency: frequencyController.text.trim(),
          startDate: startDate,
          endDate: endDate,
          veterinarian: veterinarianController.text.trim(),
          usageInstructions: instructionsController.text.trim(),
          notes: notesController.text.trim(),
          status: endDate != null && endDate!.isBefore(now)
              ? MedicineStatus.completed
              : MedicineStatus.active,
          doseLogs: existing?.doseLogs ?? const [],
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        );
        if (existing == null) {
          await HealthStorageService.addMedicine(widget.pet.id, record);
        } else {
          await HealthStorageService.updateMedicine(widget.pet.id, record);
        }
        await _load();
      } else {
        _showInputError('İlaç adı boş bırakılamaz.');
      }
    }
    _disposeControllers([
      nameController,
      dosageController,
      frequencyController,
      veterinarianController,
      instructionsController,
      notesController,
    ]);
  }

  Future<void> _showExaminationDialog({ExaminationRecord? existing}) async {
    await _showExaminationOrAppointmentDialog(false, existing: existing);
  }

  Future<void> _showAppointmentDialog() async {
    await _showExaminationOrAppointmentDialog(true);
  }

  Future<void> _showExaminationOrAppointmentDialog(
    bool appointmentOnly, {
    ExaminationRecord? existing,
  }) async {
    final reasonController = TextEditingController(
      text: existing?.examinationReason ?? '',
    );
    final veterinarianController = TextEditingController(
      text: existing?.veterinarianName ?? '',
    );
    final clinicController = TextEditingController(
      text: existing?.clinicName ?? '',
    );
    final diagnosisController = TextEditingController(
      text: existing?.diagnosis ?? '',
    );
    final treatmentController = TextEditingController(
      text: existing?.treatment ?? '',
    );
    final notesController = TextEditingController(text: existing?.notes ?? '');
    var examinationDate = appointmentOnly && existing?.nextAppointment != null
        ? existing!.nextAppointment!
        : existing?.examinationDate ??
              (appointmentOnly
                  ? DateTime.now().add(const Duration(days: 7))
                  : DateTime.now());
    DateTime? nextAppointment = existing?.nextAppointment;
    var reminderLeadDays = existing?.reminderLeadDays;
    var appointmentCompleted = existing?.appointmentCompleted ?? false;
    final previousEventDate = existing?.nextAppointment;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing != null
                ? (appointmentOnly
                      ? 'Randevuyu düzenle'
                      : 'Muayene kaydını düzenle')
                : (appointmentOnly ? 'Randevu ekle' : 'Muayene kaydı ekle'),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    appointmentOnly ? 'Randevu tarihi' : 'Muayene tarihi',
                  ),
                  subtitle: Text(_formatDate(examinationDate)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: examinationDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2040),
                    );
                    if (date != null) {
                      setDialogState(() => examinationDate = date);
                    }
                  },
                ),
                TextField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Muayene sebebi',
                  ),
                ),
                TextField(
                  controller: veterinarianController,
                  decoration: const InputDecoration(labelText: 'Veteriner'),
                ),
                TextField(
                  controller: clinicController,
                  decoration: const InputDecoration(labelText: 'Klinik'),
                ),
                TextField(
                  controller: diagnosisController,
                  decoration: const InputDecoration(labelText: 'Teşhis'),
                ),
                TextField(
                  controller: treatmentController,
                  decoration: const InputDecoration(labelText: 'Tedavi'),
                ),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(labelText: 'Not'),
                  maxLines: 2,
                ),
                if (!appointmentOnly)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sonraki randevu'),
                    subtitle: Text(
                      nextAppointment == null
                          ? 'Seçilmedi'
                          : _formatDate(nextAppointment!),
                    ),
                    trailing: const Icon(Icons.event),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate:
                            nextAppointment ??
                            examinationDate.add(const Duration(days: 30)),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2040),
                      );
                      if (picked != null) {
                        setDialogState(() => nextAppointment = picked);
                      }
                    },
                  ),
                ReminderLeadDaysPicker(
                  value: reminderLeadDays,
                  onChanged: (value) =>
                      setDialogState(() => reminderLeadDays = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      final reason = reasonController.text.trim();
      if (reason.isNotEmpty) {
        final now = DateTime.now();
        final eventDate = appointmentOnly ? examinationDate : nextAppointment;
        final eventDateChanged = previousEventDate == null
            ? eventDate != null
            : eventDate == null || !_sameDay(previousEventDate, eventDate);
        if (eventDateChanged) appointmentCompleted = false;
        final recordId = existing?.id.isNotEmpty == true
            ? existing!.id
            : 'examination_${now.microsecondsSinceEpoch}';
        final record = ExaminationRecord(
          id: recordId,
          petId: widget.pet.id,
          examinationDate: appointmentOnly && existing != null
              ? existing.examinationDate
              : examinationDate,
          veterinarianName: veterinarianController.text.trim(),
          clinicName: clinicController.text.trim(),
          examinationReason: reason,
          diagnosis: diagnosisController.text.trim(),
          treatment: treatmentController.text.trim(),
          nextAppointment: appointmentOnly ? examinationDate : nextAppointment,
          reminderLeadDays: reminderLeadDays,
          appointmentCompleted: appointmentCompleted,
          notes: notesController.text.trim(),
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        );
        if (existing == null) {
          await HealthStorageService.addExamination(widget.pet.id, record);
        } else {
          await HealthStorageService.updateExamination(widget.pet.id, record);
        }
        await _syncHealthReminder(
          eventId: healthEventReminderKey(
            widget.pet.id,
            'appointment',
            record.id,
          ),
          category: ReminderCategory.vet,
          title: reason.isEmpty ? 'Veteriner randevusu' : reason,
          eventDate: eventDate,
          leadDays: reminderLeadDays,
          completed: appointmentCompleted,
        );
        await _load();
      } else {
        _showInputError('Muayene sebebi boş bırakılamaz.');
      }
    }
    _disposeControllers([
      reasonController,
      veterinarianController,
      clinicController,
      diagnosisController,
      treatmentController,
      notesController,
    ]);
  }

  Future<void> _showDiseaseDialog() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            HealthDocumentsScreen(pet: widget.pet, theme: widget.theme),
      ),
    );
    await _load();
  }

  Future<void> _showWeightDialog({HealthMeasurement? existing}) async {
    final weightController = TextEditingController(
      text: existing?.weight.toString() ?? '',
    );
    var date = existing?.measurementDate ?? DateTime.now();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null ? 'Kilo ölçümü ekle' : 'Kilo ölçümünü düzenle',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: weightController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Kilo (kg)'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ölçüm tarihi'),
                subtitle: Text(_formatDate(date)),
                trailing: const Icon(Icons.calendar_month),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2040),
                  );
                  if (picked != null) {
                    setDialogState(() => date = picked);
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    final weight = double.tryParse(
      weightController.text.trim().replaceAll(',', '.'),
    );
    if (result == true && weight != null && weight > 0) {
      final now = DateTime.now();
      final record = HealthMeasurement(
        id: existing?.id ?? '',
        petId: widget.pet.id,
        measurementDate: date,
        weight: weight,
        notes: existing?.notes ?? '',
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      if (existing == null) {
        await HealthStorageService.addMeasurement(widget.pet.id, record);
        await PetCareStorage.saveForPet(
          widget.pet.id,
          _careData.copyWith(
            kilolar: [
              ..._careData.kilolar,
              KiloKaydi(
                id: record.id.isEmpty
                    ? 'kl_${now.microsecondsSinceEpoch}'
                    : record.id,
                tarih: date,
                kiloKg: weight,
              ),
            ],
          ),
        );
      } else {
        await HealthStorageService.updateMeasurement(widget.pet.id, record);
        final legacyWeights = _careData.kilolar;
        if (legacyWeights.any((item) => item.id == existing.id)) {
          await PetCareStorage.saveForPet(
            widget.pet.id,
            _careData.copyWith(
              kilolar: [
                ...legacyWeights.where((item) => item.id != existing.id),
                KiloKaydi(id: existing.id, tarih: date, kiloKg: weight),
              ],
            ),
          );
        }
      }
      await _load();
    }
    _disposeControllers([weightController]);
  }

  Future<void> _showLegacyControlDialog(KontrolKaydi existing) async {
    final title = TextEditingController(text: existing.baslik);
    final notes = TextEditingController(text: existing.not);
    var date = existing.planlananTarih;
    var reminderLeadDays = existing.reminderLeadDays;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Kontrol kaydını düzenle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Başlık'),
              ),
              TextField(
                controller: notes,
                decoration: const InputDecoration(labelText: 'Not'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tarih'),
                subtitle: Text(_formatDate(date)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(1990),
                    lastDate: DateTime(2040),
                  );
                  if (picked != null) {
                    setDialogState(
                      () => date = DateTime(
                        picked.year,
                        picked.month,
                        picked.day,
                        existing.hasTime ? date.hour : 0,
                        existing.hasTime ? date.minute : 0,
                      ),
                    );
                  }
                },
              ),
              ReminderLeadDaysPicker(
                value: reminderLeadDays,
                onChanged: (value) =>
                    setDialogState(() => reminderLeadDays = value),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && title.text.trim().isNotEmpty) {
      final dateChanged = !_sameDay(existing.planlananTarih, date);
      final updated = _careData.kontroller
          .map(
            (item) => item.id == existing.id
                ? KontrolKaydi(
                    id: item.id,
                    baslik: title.text.trim(),
                    planlananTarih: date,
                    tur: item.tur,
                    not: notes.text.trim(),
                    reminderLeadDays: reminderLeadDays,
                    completed: dateChanged ? false : item.completed,
                    hasTime: item.hasTime,
                    repeatIntervalMonths: item.repeatIntervalMonths,
                    completedOccurrenceDates:
                        item.completedOccurrenceDates,
                  )
                : item,
          )
          .toList();
      await PetCareStorage.saveForPet(
        widget.pet.id,
        _careData.copyWith(kontroller: updated),
      );
      await _syncHealthReminder(
        eventId: healthEventReminderKey(widget.pet.id, 'control', existing.id),
        category: existing.tur == 'Veteriner'
            ? ReminderCategory.vet
            : ReminderCategory.custom,
        title: title.text.trim(),
        eventDate: date,
        leadDays: reminderLeadDays,
        completed: dateChanged ? false : existing.completed,
        hasTime: existing.hasTime,
        repeatIntervalMonths: existing.repeatIntervalMonths,
        completedOccurrenceDates: existing.completedOccurrenceDates,
      );
      await _load();
    } else if (saved == true) {
      _showInputError('Kontrol başlığı boş bırakılamaz.');
    }
    _disposeControllers([title, notes]);
  }

  Future<void> _showParasiteDialog({ParasiteRecord? existing}) async {
    final product = TextEditingController(text: existing?.productName ?? '');
    final veterinarian = TextEditingController(
      text: existing?.veterinarian ?? '',
    );
    final notes = TextEditingController(text: existing?.notes ?? '');
    var type = existing?.type ?? ParasiteType.combined;
    var appliedDate = existing?.appliedDate ?? DateTime.now();
    DateTime? nextDueDate = existing?.nextDueDate;
    var reminderLeadDays = existing?.reminderLeadDays;
    var nextDueCompleted = existing?.nextDueCompleted ?? false;
    final previousEventDate = existing?.nextDueDate;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(
            existing == null
                ? 'Parazit uygulaması ekle'
                : 'Parazit kaydını düzenle',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<ParasiteType>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Uygulama türü'),
                  items: const [
                    DropdownMenuItem(
                      value: ParasiteType.internal,
                      child: Text('İç parazit'),
                    ),
                    DropdownMenuItem(
                      value: ParasiteType.external,
                      child: Text('Dış parazit'),
                    ),
                    DropdownMenuItem(
                      value: ParasiteType.combined,
                      child: Text('İç ve dış parazit'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) setDialogState(() => type = value);
                  },
                ),
                TextField(
                  controller: product,
                  decoration: const InputDecoration(labelText: 'Ürün / işlem'),
                ),
                TextField(
                  controller: veterinarian,
                  decoration: const InputDecoration(labelText: 'Veteriner'),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Uygulama tarihi'),
                  subtitle: Text(_formatDate(appliedDate)),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: appliedDate,
                      firstDate: DateTime(1990),
                      lastDate: DateTime(2040),
                    );
                    if (date != null) {
                      setDialogState(() => appliedDate = date);
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sonraki uygulama'),
                  subtitle: Text(
                    nextDueDate == null
                        ? 'Seçilmedi'
                        : _formatDate(nextDueDate!),
                  ),
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate:
                          nextDueDate ??
                          appliedDate.add(const Duration(days: 30)),
                      firstDate: DateTime(1990),
                      lastDate: DateTime(2040),
                    );
                    if (date != null) {
                      setDialogState(() => nextDueDate = date);
                    }
                  },
                ),
                ReminderLeadDaysPicker(
                  value: reminderLeadDays,
                  onChanged: (value) =>
                      setDialogState(() => reminderLeadDays = value),
                ),
                TextField(
                  controller: notes,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Not'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && product.text.trim().isNotEmpty) {
      final now = DateTime.now();
      final eventDateChanged = previousEventDate == null
          ? nextDueDate != null
          : nextDueDate == null || !_sameDay(previousEventDate, nextDueDate!);
      if (eventDateChanged) nextDueCompleted = false;
      final recordId = existing?.id.isNotEmpty == true
          ? existing!.id
          : 'parasite_${now.microsecondsSinceEpoch}';
      final record = ParasiteRecord(
        id: recordId,
        petId: widget.pet.id,
        type: type,
        productName: product.text.trim(),
        appliedDate: appliedDate,
        nextDueDate: nextDueDate,
        reminderLeadDays: reminderLeadDays,
        nextDueCompleted: nextDueCompleted,
        veterinarian: veterinarian.text.trim(),
        notes: notes.text.trim(),
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      if (existing == null) {
        await HealthStorageService.addParasite(widget.pet.id, record);
      } else {
        await HealthStorageService.updateParasite(widget.pet.id, record);
      }
      await _syncHealthReminder(
        eventId: healthEventReminderKey(widget.pet.id, 'parasite', record.id),
        category: ReminderCategory.custom,
        title: product.text.trim(),
        eventDate: nextDueDate,
        leadDays: reminderLeadDays,
        completed: nextDueCompleted,
      );
      await _load();
    } else if (saved == true) {
      _showInputError('Ürün veya işlem adı boş bırakılamaz.');
    }
    _disposeControllers([product, veterinarian, notes]);
  }

  Future<void> _completeVaccineEvent(VaccineRecord record) async {
    final completed = record.copyWith(
      status: VaccineStatus.completed,
      calendarEventCompleted: true,
      updatedAt: DateTime.now(),
    );
    await HealthStorageService.updateVaccine(widget.pet.id, completed);
    await _syncLegacyVaccineRecord(completed);
    await ReminderNotificationService.instance.cancelHealthEvent(
      healthEventReminderKey(widget.pet.id, 'vaccine', record.id),
    );
    await _load();
  }

  Future<void> _syncLegacyVaccineRecord(VaccineRecord record) async {
    AsiKaydi? legacyRecord;
    for (final item in _careData.asilar) {
      if (item.id == record.id) {
        legacyRecord = item;
        break;
      }
    }
    if (legacyRecord == null) return;
    final legacyCompleted =
        record.calendarEventCompleted ||
        (record.nextDueDate == null &&
            record.status == VaccineStatus.completed);
    final updatedLegacy = AsiKaydi(
      id: legacyRecord.id,
      asiAdi: record.vaccineName,
      planlananTarih: record.nextDueDate ?? record.vaccineDate,
      yapilanTarih: legacyCompleted
          ? legacyRecord.yapilanTarih ?? record.vaccineDate
          : null,
      not: record.notes,
      reminderLeadDays: record.reminderLeadDays,
    );
    await PetCareStorage.saveForPet(
      widget.pet.id,
      _careData.copyWith(
        asilar: [
          for (final item in _careData.asilar)
            if (item.id == record.id) updatedLegacy else item,
        ],
      ),
    );
  }

  Future<void> _completeAppointment(ExaminationRecord record) async {
    await HealthStorageService.updateExamination(
      widget.pet.id,
      record.copyWith(appointmentCompleted: true, updatedAt: DateTime.now()),
    );
    await ReminderNotificationService.instance.cancelHealthEvent(
      healthEventReminderKey(widget.pet.id, 'appointment', record.id),
    );
    await _load();
  }

  Future<void> _completeParasiteEvent(ParasiteRecord record) async {
    await HealthStorageService.updateParasite(
      widget.pet.id,
      record.copyWith(nextDueCompleted: true, updatedAt: DateTime.now()),
    );
    await ReminderNotificationService.instance.cancelHealthEvent(
      healthEventReminderKey(widget.pet.id, 'parasite', record.id),
    );
    await _load();
  }

  Future<void> _completeLegacyControl(KontrolKaydi control) async {
    final updatedControls = _careData.kontroller
        .map(
          (item) => item.id == control.id
              ? KontrolKaydi(
                  id: item.id,
                  baslik: item.baslik,
                  planlananTarih: item.planlananTarih,
                  tur: item.tur,
                  not: item.not,
                  reminderLeadDays: item.reminderLeadDays,
                  completed: item.repeatIntervalMonths == 0,
                  hasTime: item.hasTime,
                  repeatIntervalMonths: item.repeatIntervalMonths,
                  completedOccurrenceDates:
                      item.repeatIntervalMonths == 0
                          ? item.completedOccurrenceDates
                          : {
                              ...item.completedOccurrenceDates,
                              '${item.planlananTarih.year.toString().padLeft(4, '0')}-'
                                  '${item.planlananTarih.month.toString().padLeft(2, '0')}-'
                                  '${item.planlananTarih.day.toString().padLeft(2, '0')}',
                            }.toList(),
                )
              : item,
        )
        .toList();
    await PetCareStorage.saveForPet(
      widget.pet.id,
      _careData.copyWith(kontroller: updatedControls),
    );
    await ReminderNotificationService.instance.cancelHealthEvent(
      healthEventReminderKey(widget.pet.id, 'control', control.id),
    );
    await _load();
  }

  Future<void> _showExpenseDialog({HealthExpenseRecord? existing}) async {
    final amount = TextEditingController(
      text: existing?.amount.toString() ?? '',
    );
    final category = TextEditingController(text: existing?.category ?? '');
    final notes = TextEditingController(text: existing?.notes ?? '');
    var date = existing?.date ?? DateTime.now();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Masraf ekle' : 'Masrafı düzenle'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Tutar (TL)',
                  suffixText: '₺',
                ),
              ),
              TextField(
                controller: category,
                decoration: const InputDecoration(labelText: 'Kategori'),
              ),
              TextField(
                controller: notes,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Not'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tarih'),
                subtitle: Text(_formatDate(date)),
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(1990),
                    lastDate: DateTime(2040),
                  );
                  if (picked != null) setDialogState(() => date = picked);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    final parsedAmount = double.tryParse(
      amount.text.trim().replaceAll(',', '.'),
    );
    if (saved == true) {
      if (parsedAmount == null || parsedAmount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Geçerli ve pozitif bir tutar girin.')),
        );
      } else {
        final record = HealthExpenseRecord(
          id: existing?.id ?? '',
          petId: widget.pet.id,
          amount: parsedAmount,
          currency: existing?.currency ?? 'TRY',
          date: date,
          category: category.text.trim().isEmpty
              ? 'Diğer'
              : category.text.trim(),
          notes: notes.text.trim(),
        );
        if (existing == null) {
          await HealthStorageService.addExpense(widget.pet.id, record);
        } else {
          await HealthStorageService.updateExpense(widget.pet.id, record);
        }
        await _load();
      }
    }
    _disposeControllers([amount, category, notes]);
  }

  Future<void> _showSymptomDialog({SymptomLogRecord? existing}) async {
    final symptom = TextEditingController(text: existing?.symptom ?? '');
    final notes = TextEditingController(text: existing?.notes ?? '');
    final severity = TextEditingController(
      text: existing?.severity?.toString() ?? '',
    );
    var date = existing?.recordedAt ?? DateTime.now();
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'Gözlem ekle' : 'Gözlemi düzenle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: symptom,
                  decoration: const InputDecoration(
                    labelText: 'Belirti / gözlem',
                  ),
                ),
                TextField(
                  controller: notes,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: 'Not'),
                ),
                TextField(
                  controller: severity,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Şiddet (1-5, isteğe bağlı)',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tarih'),
                  subtitle: Text(_formatDate(date)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(1990),
                      lastDate: DateTime(2040),
                    );
                    if (picked != null) setDialogState(() => date = picked);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
    if (saved == true && symptom.text.trim().isNotEmpty) {
      final parsedSeverity = int.tryParse(severity.text.trim());
      if (parsedSeverity != null &&
          (parsedSeverity < 1 || parsedSeverity > 5)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Şiddet değeri 1 ile 5 arasında olmalı.'),
          ),
        );
      } else {
        final record = SymptomLogRecord(
          id: existing?.id ?? '',
          petId: widget.pet.id,
          recordedAt: date,
          symptom: symptom.text.trim(),
          notes: notes.text.trim(),
          severity: parsedSeverity,
        );
        if (existing == null) {
          await HealthStorageService.addSymptomLog(widget.pet.id, record);
        } else {
          await HealthStorageService.updateSymptomLog(widget.pet.id, record);
        }
        await _load();
      }
    } else if (saved == true) {
      _showInputError('Belirti veya gözlem alanı boş bırakılamaz.');
    }
    _disposeControllers([symptom, notes, severity]);
  }

  Future<void> _showVeterinarianCardDialog() async {
    final existing = _data.veterinarianCard ?? const VeterinarianCard();
    final name = TextEditingController(text: existing.veterinarianName);
    final clinic = TextEditingController(text: existing.clinicName);
    final phone = TextEditingController(text: existing.phone);
    final address = TextEditingController(text: existing.address);
    final email = TextEditingController(text: existing.email);
    final notes = TextEditingController(text: existing.notes);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Veteriner kartını düzenle'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Veteriner adı'),
              ),
              TextField(
                controller: clinic,
                decoration: const InputDecoration(labelText: 'Klinik'),
              ),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Telefon'),
              ),
              TextField(
                controller: address,
                decoration: const InputDecoration(labelText: 'Adres'),
              ),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'E-posta'),
              ),
              TextField(
                controller: notes,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Not'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    if (saved == true) {
      final card = VeterinarianCard(
        veterinarianName: name.text.trim(),
        clinicName: clinic.text.trim(),
        phone: phone.text.trim(),
        address: address.text.trim(),
        email: email.text.trim(),
        notes: notes.text.trim(),
      );
      await HealthStorageService.saveVeterinarianCard(widget.pet.id, card);
      await _load();
    }
    _disposeControllers([name, clinic, phone, address, email, notes]);
  }

  Future<void> _logMedicineDose(
    MedicineRecord medicine,
    MedicineDoseStatus status,
  ) async {
    final now = DateTime.now();
    await HealthStorageService.updateMedicine(
      widget.pet.id,
      medicine.copyWith(
        doseLogs: [
          ...medicine.doseLogs,
          MedicineDoseLog(
            id: 'dose_${now.microsecondsSinceEpoch}',
            recordedAt: now,
            status: status,
          ),
        ],
        updatedAt: now,
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        foregroundColor: theme.textOnPrimary,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: theme.appBarGradient),
          ),
        ),
      ),
      floatingActionButton: _canAdd
          ? FloatingActionButton.extended(
              onPressed: _addRecord,
              backgroundColor: theme.accentForSurface,
              foregroundColor: theme.textOnPrimary,
              icon: const Icon(Icons.add),
              label: const Text('Yeni kayıt'),
            )
          : null,
      body: _loading
          ? Center(
              child: CircularProgressIndicator(color: theme.accentForSurface),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: _buildModuleContent(theme),
              ),
            ),
    );
  }

  List<Widget> _buildModuleContent(FurColorTheme theme) {
    switch (widget.module) {
      case HealthModule.vaccines:
        if (_data.vaccines.isEmpty) {
          return [_empty('Henüz aşı kaydı bulunmuyor.')];
        }
        final sorted = [..._data.vaccines]
          ..sort((a, b) => b.vaccineDate.compareTo(a.vaccineDate));
        return sorted
            .map(
              (record) => _recordCard(
                theme,
                icon: Icons.vaccines_outlined,
                title: record.vaccineName,
                subtitle:
                    '${_formatDate(record.vaccineDate)}'
                    '${record.nextDueDate == null ? '' : ' · Sonraki: ${_formatDate(record.nextDueDate!)}'}',
                onEdit: () => _showVaccineDialog(existing: record),
                actions:
                    record.calendarEventCompleted ||
                        (record.nextDueDate == null &&
                            record.status == VaccineStatus.completed)
                    ? const []
                    : [
                        TextButton(
                          onPressed: () => _completeVaccineEvent(record),
                          child: const Text('Yapıldı'),
                        ),
                      ],
                onDelete: () => _confirmDelete(record.vaccineName, () async {
                  await HealthStorageService.deleteVaccine(
                    widget.pet.id,
                    record.id,
                  );
                  await ReminderNotificationService.instance.cancelHealthEvent(
                    healthEventReminderKey(widget.pet.id, 'vaccine', record.id),
                  );
                }),
              ),
            )
            .toList();
      case HealthModule.medicines:
        if (_data.medicines.isEmpty) {
          return [_empty('Henüz ilaç kaydı bulunmuyor.')];
        }
        final sorted = [..._data.medicines]
          ..sort((a, b) => b.startDate.compareTo(a.startDate));
        return sorted
            .map(
              (record) => _recordCard(
                theme,
                icon: Icons.medication_outlined,
                title: record.medicineName,
                subtitle:
                    '${record.frequency.isEmpty ? 'Sıklık belirtilmedi' : record.frequency}'
                    ' · ${record.status == MedicineStatus.active ? 'Aktif' : 'Tamamlandı'}'
                    ' · ${record.doseLogs.where((log) => log.status == MedicineDoseStatus.taken).length} doz alındı',
                onEdit: () => _showMedicineDialog(existing: record),
                actions: [
                  TextButton(
                    onPressed: () =>
                        _logMedicineDose(record, MedicineDoseStatus.taken),
                    child: const Text('Doz alındı'),
                  ),
                  TextButton(
                    onPressed: () =>
                        _logMedicineDose(record, MedicineDoseStatus.skipped),
                    child: const Text('Atlandı'),
                  ),
                ],
                onDelete: () => _confirmDelete(
                  record.medicineName,
                  () => HealthStorageService.deleteMedicine(
                    widget.pet.id,
                    record.id,
                  ),
                ),
              ),
            )
            .toList();
      case HealthModule.examinations:
        if (_data.examinations.isEmpty) {
          return [_empty('Henüz veteriner muayene kaydı bulunmuyor.')];
        }
        final sorted = [..._data.examinations]
          ..sort((a, b) => b.examinationDate.compareTo(a.examinationDate));
        return sorted
            .map(
              (record) => _recordCard(
                theme,
                icon: Icons.local_hospital_outlined,
                title: record.examinationReason.isEmpty
                    ? 'Veteriner muayenesi'
                    : record.examinationReason,
                subtitle:
                    '${_formatDate(record.examinationDate)}'
                    '${record.veterinarianName.isEmpty ? '' : ' · ${record.veterinarianName}'}',
                onEdit: () => _showExaminationDialog(existing: record),
                actions:
                    record.nextAppointment == null ||
                        record.appointmentCompleted
                    ? const []
                    : [
                        TextButton(
                          onPressed: () => _completeAppointment(record),
                          child: const Text('Randevu yapıldı'),
                        ),
                      ],
                onDelete: () => _confirmDelete('Muayene kaydı', () async {
                  await HealthStorageService.deleteExamination(
                    widget.pet.id,
                    record.id,
                  );
                  await ReminderNotificationService.instance.cancelHealthEvent(
                    healthEventReminderKey(
                      widget.pet.id,
                      'appointment',
                      record.id,
                    ),
                  );
                }),
              ),
            )
            .toList();
      case HealthModule.documents:
        final documents = <Widget>[];
        for (final disease in _data.diseases) {
          documents.add(
            _recordCard(
              theme,
              icon: Icons.assignment_outlined,
              title: disease.diseaseName,
              subtitle: 'Hastalık · ${_formatDate(disease.diagnosisDate)}',
            ),
          );
        }
        for (final exam in _data.examinations) {
          documents.add(
            _recordCard(
              theme,
              icon: Icons.description_outlined,
              title: exam.examinationReason.isEmpty
                  ? 'Muayene kaydı'
                  : exam.examinationReason,
              subtitle: 'Muayene · ${_formatDate(exam.examinationDate)}',
            ),
          );
        }
        if (documents.isEmpty) {
          return [_empty('Henüz sağlık belgesi veya geçmiş kaydı bulunmuyor.')];
        }
        return documents;
      case HealthModule.appointments:
        final appointments = <Widget>[];
        for (final vaccine in _data.vaccines) {
          final dueDate =
              vaccine.nextDueDate ??
              (vaccine.status == VaccineStatus.completed
                  ? null
                  : vaccine.vaccineDate);
          if (dueDate != null && !vaccine.calendarEventCompleted) {
            appointments.add(
              _recordCard(
                theme,
                icon: Icons.vaccines_outlined,
                title: vaccine.vaccineName,
                subtitle: 'Aşı · ${_formatDate(dueDate)}',
                onEdit: () => _showVaccineDialog(existing: vaccine),
                actions: [
                  TextButton(
                    onPressed: () => _completeVaccineEvent(vaccine),
                    child: const Text('Yapıldı'),
                  ),
                ],
              ),
            );
          }
        }
        for (final exam in _data.examinations) {
          if (exam.nextAppointment != null && !exam.appointmentCompleted) {
            appointments.add(
              _recordCard(
                theme,
                icon: Icons.event_available_outlined,
                title: exam.examinationReason.isEmpty
                    ? 'Veteriner kontrolü'
                    : exam.examinationReason,
                subtitle: 'Randevu · ${_formatDate(exam.nextAppointment!)}',
                onEdit: () =>
                    _showExaminationOrAppointmentDialog(true, existing: exam),
                actions: [
                  TextButton(
                    onPressed: () => _completeAppointment(exam),
                    child: const Text('Randevu yapıldı'),
                  ),
                ],
              ),
            );
          }
        }
        for (final parasite in _data.parasites) {
          if (parasite.nextDueDate != null && !parasite.nextDueCompleted) {
            appointments.add(
              _recordCard(
                theme,
                icon: Icons.pest_control_outlined,
                title: parasite.productName,
                subtitle:
                    'Parazit uygulaması · ${_formatDate(parasite.nextDueDate!)}',
                onEdit: () => _showParasiteDialog(existing: parasite),
                actions: [
                  TextButton(
                    onPressed: () => _completeParasiteEvent(parasite),
                    child: const Text('Yapıldı'),
                  ),
                ],
              ),
            );
          }
        }
        final today = DateTime.now();
        final start = DateTime(today.year, today.month, today.day);
        for (final control in _careData.kontroller.where(
          (item) =>
              !item.completed &&
              !DateTime(
                item.planlananTarih.year,
                item.planlananTarih.month,
                item.planlananTarih.day,
              ).isBefore(start),
        )) {
          appointments.add(
            _recordCard(
              theme,
              icon: Icons.event_outlined,
              title: control.baslik,
              subtitle: 'Kontrol · ${_formatDate(control.planlananTarih)}',
              onEdit: () => _showLegacyControlDialog(control),
              actions: [
                TextButton(
                  onPressed: () => _completeLegacyControl(control),
                  child: const Text('Yapıldı'),
                ),
              ],
              onDelete: () => _confirmDelete(control.baslik, () async {
                await PetCareStorage.saveForPet(
                  widget.pet.id,
                  _careData.copyWith(
                    kontroller: _careData.kontroller
                        .where((item) => item.id != control.id)
                        .toList(),
                  ),
                );
                await ReminderNotificationService.instance.cancelHealthEvent(
                  healthEventReminderKey(widget.pet.id, 'control', control.id),
                );
              }),
            ),
          );
        }
        if (appointments.isEmpty) {
          return [_empty('Yaklaşan randevu bulunmuyor.')];
        }
        return appointments;
      case HealthModule.statistics:
        final measurements = <HealthMeasurement>[
          ..._data.measurements,
          ..._careData.kilolar.map(
            (record) => HealthMeasurement(
              id: record.id,
              petId: widget.pet.id,
              measurementDate: record.tarih,
              weight: record.kiloKg,
              createdAt: record.tarih,
              updatedAt: record.tarih,
            ),
          ),
        ]..sort((a, b) => b.measurementDate.compareTo(a.measurementDate));
        if (measurements.isEmpty) {
          return [_empty('Henüz kilo ölçümü bulunmuyor.')];
        }
        return measurements
            .map(
              (record) => _recordCard(
                theme,
                icon: Icons.monitor_weight_outlined,
                title: '${record.weight.toStringAsFixed(1)} kg',
                subtitle: _formatDate(record.measurementDate),
                onEdit: () => _showWeightDialog(existing: record),
                onDelete: () => _confirmDelete(
                  'Kilo ölçümü',
                  () => HealthStorageService.deleteMeasurement(
                    widget.pet.id,
                    record.id,
                  ),
                ),
              ),
            )
            .toList();
      case HealthModule.parasites:
        if (_data.parasites.isEmpty) {
          return [_empty('Henüz parazit uygulaması kaydı bulunmuyor.')];
        }
        final parasites = [..._data.parasites]
          ..sort((a, b) => b.appliedDate.compareTo(a.appliedDate));
        return parasites
            .map(
              (record) => _recordCard(
                theme,
                icon: Icons.pest_control_outlined,
                title: record.productName,
                subtitle:
                    '${record.type == ParasiteType.internal
                        ? 'İç parazit'
                        : record.type == ParasiteType.external
                        ? 'Dış parazit'
                        : 'İç ve dış parazit'} · ${_formatDate(record.appliedDate)}'
                    '${record.nextDueDate == null ? '' : ' · Sonraki: ${_formatDate(record.nextDueDate!)}'}',
                onEdit: () => _showParasiteDialog(existing: record),
                actions: record.nextDueDate == null || record.nextDueCompleted
                    ? const []
                    : [
                        TextButton(
                          onPressed: () => _completeParasiteEvent(record),
                          child: const Text('Yapıldı'),
                        ),
                      ],
                onDelete: () => _confirmDelete(record.productName, () async {
                  await HealthStorageService.deleteParasite(
                    widget.pet.id,
                    record.id,
                  );
                  await ReminderNotificationService.instance.cancelHealthEvent(
                    healthEventReminderKey(
                      widget.pet.id,
                      'parasite',
                      record.id,
                    ),
                  );
                }),
              ),
            )
            .toList();
      case HealthModule.expenses:
        final expenses = [..._data.expenses]
          ..sort((a, b) => b.date.compareTo(a.date));
        return [
          _recordCard(
            theme,
            icon: Icons.account_balance_wallet_outlined,
            title: 'Bu ay toplam',
            subtitle:
                '${monthlyHealthExpenseTotal(_data.expenses, DateTime.now()).toStringAsFixed(2)} ₺',
          ),
          if (expenses.isEmpty)
            _empty('Henüz sağlık harcaması kaydı bulunmuyor.')
          else
            ...expenses.map(
              (record) => _recordCard(
                theme,
                icon: Icons.receipt_long_outlined,
                title: '${record.amount.toStringAsFixed(2)} ${record.currency}',
                subtitle:
                    '${record.category} · ${_formatDate(record.date)}'
                    '${record.notes.isEmpty ? '' : ' · ${record.notes}'}',
                onEdit: () => _showExpenseDialog(existing: record),
                onDelete: () => _confirmDelete(
                  'Harcama',
                  () => HealthStorageService.deleteExpense(
                    widget.pet.id,
                    record.id,
                  ),
                ),
              ),
            ),
        ];
      case HealthModule.symptoms:
        if (_data.symptomLogs.isEmpty) {
          return [_empty('Henüz belirti veya gözlem kaydı bulunmuyor.')];
        }
        final logs = [..._data.symptomLogs]
          ..sort((a, b) => b.recordedAt.compareTo(a.recordedAt));
        return logs
            .map(
              (record) => _recordCard(
                theme,
                icon: Icons.notes_outlined,
                title: record.symptom,
                subtitle:
                    '${_formatDate(record.recordedAt)}'
                    '${record.severity == null ? '' : ' · Şiddet ${record.severity}/5'}'
                    '${record.notes.isEmpty ? '' : ' · ${record.notes}'}',
                onEdit: () => _showSymptomDialog(existing: record),
                onDelete: () => _confirmDelete(
                  record.symptom,
                  () => HealthStorageService.deleteSymptomLog(
                    widget.pet.id,
                    record.id,
                  ),
                ),
              ),
            )
            .toList();
      case HealthModule.veterinarian:
        final card = _data.veterinarianCard;
        if (card == null ||
            [
              card.veterinarianName,
              card.clinicName,
              card.phone,
              card.address,
              card.email,
              card.notes,
            ].every((value) => value.isEmpty)) {
          return [_empty('Veteriner iletişim kartı henüz eklenmedi.')];
        }
        return [
          _recordCard(
            theme,
            icon: Icons.local_hospital_outlined,
            title: card.veterinarianName.isEmpty
                ? card.clinicName
                : card.veterinarianName,
            subtitle: [
              card.clinicName,
              card.phone,
              card.address,
              card.email,
              card.notes,
            ].where((value) => value.isNotEmpty).join(' · '),
            onEdit: _showVeterinarianCardDialog,
          ),
        ];
    }
  }

  Widget _empty(String message) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        Icon(Icons.inbox_outlined, size: 38, color: widget.theme.primary),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center),
      ],
    ),
  );

  Widget _recordCard(
    FurColorTheme theme, {
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
    List<Widget> actions = const [],
  }) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: theme.primary.withValues(alpha: .12)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: theme.light,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: theme.accentForSurface),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: 'Düzenle',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, color: Colors.grey),
              ),
            if (onDelete != null)
              IconButton(
                tooltip: 'Sil',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline, color: Colors.grey),
              ),
          ],
        ),
        if (actions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 52),
            child: Wrap(spacing: 4, children: actions),
          ),
      ],
    ),
  );

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}
