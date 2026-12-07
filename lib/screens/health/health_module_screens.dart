import 'package:flutter/material.dart';

import '../../main.dart';
import '../../models/health/examination_record.dart';
import '../../models/health/health_measurement.dart';
import '../../models/health/medicine_record.dart';
import '../../models/health/vaccine_record.dart';
import '../../services/health_storage_service.dart';
import 'health_documents_screen.dart';

enum HealthModule {
  vaccines,
  examinations,
  documents,
  appointments,
  medicines,
  statistics,
}

class HealthModuleScreen extends StatefulWidget {
  final Pet pet;
  final HealthModule module;
  final FurColorTheme theme;

  const HealthModuleScreen({
    super.key,
    required this.pet,
    required this.module,
    required this.theme,
  });

  @override
  State<HealthModuleScreen> createState() => _HealthModuleScreenState();
}

class _HealthModuleScreenState extends State<HealthModuleScreen> {
  HealthData _data = HealthData.empty();
  PetCareData _careData = PetCareData.empty();
  bool _loading = true;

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
    }
  }

  bool get _canAdd => true;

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
    }
  }

  Future<void> _showVaccineDialog() async {
    final nameController = TextEditingController();
    final veterinarianController = TextEditingController();
    final clinicController = TextEditingController();
    final notesController = TextEditingController();
    var vaccineDate = DateTime.now();
    DateTime? nextDueDate;
    var completed = false;
    final now = DateTime.now();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Aşı kaydı ekle'),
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
      nameController.dispose();
      veterinarianController.dispose();
      clinicController.dispose();
      notesController.dispose();
      return;
    }
    final name = nameController.text.trim();
    if (name.isEmpty) return;
    final record = VaccineRecord(
      id: '',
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
      createdAt: now,
      updatedAt: now,
    );
    await HealthStorageService.addVaccine(widget.pet.id, record);
    await _load();
    nameController.dispose();
    veterinarianController.dispose();
    clinicController.dispose();
    notesController.dispose();
  }

  Future<void> _showMedicineDialog() async {
    final nameController = TextEditingController();
    final dosageController = TextEditingController();
    final frequencyController = TextEditingController();
    final veterinarianController = TextEditingController();
    final instructionsController = TextEditingController();
    final notesController = TextEditingController();
    var startDate = DateTime.now();
    DateTime? endDate;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('İlaç kaydı ekle'),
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
        await HealthStorageService.addMedicine(
          widget.pet.id,
          MedicineRecord(
            id: '',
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
            createdAt: now,
            updatedAt: now,
          ),
        );
        await _load();
      }
    }
    nameController.dispose();
    dosageController.dispose();
    frequencyController.dispose();
    veterinarianController.dispose();
    instructionsController.dispose();
    notesController.dispose();
  }

  Future<void> _showExaminationDialog() async {
    await _showExaminationOrAppointmentDialog(false);
  }

  Future<void> _showAppointmentDialog() async {
    await _showExaminationOrAppointmentDialog(true);
  }

  Future<void> _showExaminationOrAppointmentDialog(bool appointmentOnly) async {
    final reasonController = TextEditingController();
    final veterinarianController = TextEditingController();
    final clinicController = TextEditingController();
    final diagnosisController = TextEditingController();
    final treatmentController = TextEditingController();
    final notesController = TextEditingController();
    var examinationDate = appointmentOnly
        ? DateTime.now().add(const Duration(days: 7))
        : DateTime.now();
    DateTime? nextAppointment;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(appointmentOnly ? 'Randevu ekle' : 'Muayene kaydı ekle'),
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
        await HealthStorageService.addExamination(
          widget.pet.id,
          ExaminationRecord(
            id: '',
            petId: widget.pet.id,
            examinationDate: examinationDate,
            veterinarianName: veterinarianController.text.trim(),
            clinicName: clinicController.text.trim(),
            examinationReason: reason,
            diagnosis: diagnosisController.text.trim(),
            treatment: treatmentController.text.trim(),
            nextAppointment: appointmentOnly
                ? examinationDate
                : nextAppointment,
            notes: notesController.text.trim(),
            createdAt: now,
            updatedAt: now,
          ),
        );
        await _load();
      }
    }
    reasonController.dispose();
    veterinarianController.dispose();
    clinicController.dispose();
    diagnosisController.dispose();
    treatmentController.dispose();
    notesController.dispose();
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

  Future<void> _showWeightDialog() async {
    final weightController = TextEditingController();
    var date = DateTime.now();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Kilo ölçümü ekle'),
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
    weightController.dispose();
    if (result == true && weight != null && weight > 0) {
      final now = DateTime.now();
      await HealthStorageService.addMeasurement(
        widget.pet.id,
        HealthMeasurement(
          id: '',
          petId: widget.pet.id,
          measurementDate: date,
          weight: weight,
          createdAt: now,
          updatedAt: now,
        ),
      );
      await PetCareStorage.saveForPet(
        widget.pet.id,
        _careData.copyWith(
          kilolar: [
            ..._careData.kilolar,
            KiloKaydi(
              id: 'kl_${now.microsecondsSinceEpoch}',
              tarih: date,
              kiloKg: weight,
            ),
          ],
        ),
      );
      await _load();
    }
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
                onDelete: () => _confirmDelete(
                  record.vaccineName,
                  () => HealthStorageService.deleteVaccine(
                    widget.pet.id,
                    record.id,
                  ),
                ),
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
                    ' · ${record.status == MedicineStatus.active ? 'Aktif' : 'Tamamlandı'}',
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
          if (vaccine.nextDueDate != null) {
            appointments.add(
              _recordCard(
                theme,
                icon: Icons.vaccines_outlined,
                title: vaccine.vaccineName,
                subtitle: 'Aşı · ${_formatDate(vaccine.nextDueDate!)}',
              ),
            );
          }
        }
        for (final exam in _data.examinations) {
          if (exam.nextAppointment != null) {
            appointments.add(
              _recordCard(
                theme,
                icon: Icons.event_available_outlined,
                title: exam.examinationReason.isEmpty
                    ? 'Veteriner kontrolü'
                    : exam.examinationReason,
                subtitle: 'Randevu · ${_formatDate(exam.nextAppointment!)}',
              ),
            );
          }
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
              ),
            )
            .toList();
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
    VoidCallback? onDelete,
  }) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: theme.primary.withValues(alpha: .12)),
    ),
    child: Row(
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
        if (onDelete != null)
          IconButton(
            tooltip: 'Sil',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, color: Colors.grey),
          ),
      ],
    ),
  );

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}
