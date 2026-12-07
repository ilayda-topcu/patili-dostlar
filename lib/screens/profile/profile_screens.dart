import 'package:flutter/material.dart';
import 'package:patili_dostlar/main.dart';
import 'package:patili_dostlar/reminder_system.dart';
import 'package:patili_dostlar/services/app_settings_storage.dart';

const String _buildName = String.fromEnvironment(
  'FLUTTER_BUILD_NAME',
  defaultValue: '1.0.0',
);
const String _buildNumber = String.fromEnvironment(
  'FLUTTER_BUILD_NUMBER',
  defaultValue: '1',
);
const String patiliDostlarAppVersion = '$_buildName+$_buildNumber';

class SettingsScreen extends StatefulWidget {
  final Pet pet;
  final bool isDarkMode;
  final Future<void> Function(bool) onThemeModeChanged;
  final Future<void> Function(Pet) onUpdatePet;

  const SettingsScreen({
    super.key,
    required this.pet,
    required this.isDarkMode,
    required this.onThemeModeChanged,
    required this.onUpdatePet,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppSettings _settings = const AppSettings();
  late Pet _pet;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pet = widget.pet;
    _settings = AppSettings(darkMode: widget.isDarkMode);
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final settings = await AppSettingsStorage.load();
      if (!mounted) return;
      setState(() {
        _settings = settings;
        _loading = false;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Ayarlar yüklenemedi: $error';
        _loading = false;
      });
    }
  }

  Future<void> _saveSettings(
    AppSettings updated, {
    bool notificationsChanged = false,
    bool themeChanged = false,
  }) async {
    final wasNotificationsEnabled = _settings.notificationsEnabled;
    try {
      await AppSettingsStorage.save(updated);
    } on Exception catch (error) {
      if (mounted) _showMessage('Ayar kaydedilemedi: $error');
      return;
    }
    if (!mounted) return;
    setState(() => _settings = updated);
    if (themeChanged) {
      await widget.onThemeModeChanged(updated.darkMode);
    }
    if (notificationsChanged) {
      try {
        if (updated.notificationsEnabled && !wasNotificationsEnabled) {
          final granted = await ReminderNotificationService.instance
              .requestPermission();
          if (!granted && mounted) {
            _showMessage(
              'Bildirim izni verilmedi. Cihaz ayarlarından izni açabilirsiniz.',
            );
          }
        }
        await ReminderNotificationService.instance.rescheduleAll();
      } on Exception catch (error) {
        if (mounted) {
          _showMessage(
            'Tercih kaydedildi ancak bildirimler güncellenemedi: $error',
          );
        }
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _updatePetAccent(int? color) async {
    try {
      final updatedPet = _pet.copyWith(
        customThemeColor: color,
        clearCustomThemeColor: color == null,
      );
      await widget.onUpdatePet(updatedPet);
      if (mounted) setState(() => _pet = updatedPet);
    } on Exception catch (error) {
      if (mounted) _showMessage('Renk tercihi kaydedilemedi: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = _pet.colorTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Ayarlar')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  if (_error != null)
                    _SettingsError(message: _error!, onRetry: _loadSettings),
                  _SettingsSection(
                    icon: Icons.palette_outlined,
                    title: 'Görünüm',
                    theme: theme,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Koyu tema'),
                        subtitle: const Text('Tercih bu cihazda saklanır.'),
                        value: _settings.darkMode,
                        onChanged: (value) => _saveSettings(
                          _settings.copyWith(darkMode: value),
                          themeChanged: true,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: theme.light,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: theme.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.visibility_outlined, color: theme.dark),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${_pet.name} için FurColorTheme önizlemesi',
                                style: TextStyle(
                                  color: theme.dark,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: theme.accentForSurface,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Vurgu rengi aktif hayvanın profil tercihine kaydedilir.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      ThemeAccentPicker(
                        theme: theme,
                        selectedColor: _pet.customThemeColor,
                        onChanged: _updatePetAccent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _SettingsSection(
                    icon: Icons.notifications_active_outlined,
                    title: 'Bildirimler',
                    theme: theme,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Tüm hatırlatıcı bildirimleri'),
                        subtitle: const Text(
                          'Kapalıysa uygulama hatırlatıcı bildirimlerini planlamaz.',
                        ),
                        value: _settings.notificationsEnabled,
                        onChanged: (value) => _saveSettings(
                          _settings.copyWith(notificationsEnabled: value),
                          notificationsChanged: true,
                        ),
                      ),
                      const Divider(),
                      _notificationSwitch(
                        title: 'Aşı hatırlatıcıları',
                        value: _settings.vaccineRemindersEnabled,
                        onChanged: (value) => _saveSettings(
                          _settings.copyWith(vaccineRemindersEnabled: value),
                          notificationsChanged: true,
                        ),
                      ),
                      _notificationSwitch(
                        title: 'İlaç hatırlatıcıları',
                        value: _settings.medicineRemindersEnabled,
                        onChanged: (value) => _saveSettings(
                          _settings.copyWith(medicineRemindersEnabled: value),
                          notificationsChanged: true,
                        ),
                      ),
                      _notificationSwitch(
                        title: 'Veteriner randevuları',
                        value: _settings.veterinarianRemindersEnabled,
                        onChanged: (value) => _saveSettings(
                          _settings.copyWith(
                            veterinarianRemindersEnabled: value,
                          ),
                          notificationsChanged: true,
                        ),
                      ),
                      _notificationSwitch(
                        title: 'Diğer bakım hatırlatıcıları',
                        value: _settings.otherRemindersEnabled,
                        onChanged: (value) => _saveSettings(
                          _settings.copyWith(otherRemindersEnabled: value),
                          notificationsChanged: true,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _SettingsSection(
                    icon: Icons.storage_outlined,
                    title: 'Veri yönetimi',
                    theme: theme,
                    children: [
                      const Text(
                        'Hayvan ve bakım kayıtları cihazda SharedPreferences içinde tutulur. Sağlık belgelerinin dosyaları uygulamanın özel dosya alanında, belge bilgileri ise cihazda saklanır.',
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Bu sürümde uygulama içi yedekleme/geri yükleme veya tüm verileri silme aracı bulunmuyor. Verilerinizi kaybetmemek için uygulamayı kaldırmadan önce dosyalarınızı ayrıca koruyun.',
                      ),
                      const SizedBox(height: 8),
                      TextButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const PrivacyDataScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.privacy_tip_outlined),
                        label: const Text('Gizlilik ve veri ayrıntıları'),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _notificationSwitch({
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      value: value,
      onChanged: _settings.notificationsEnabled ? onChanged : null,
    );
  }
}

class SupportScreen extends StatefulWidget {
  final FurColorTheme theme;

  const SupportScreen({super.key, required this.theme});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  bool _attemptedSubmit = false;

  static const _questions = <(String, String)>[
    (
      'Hayvan profili nasıl oluşturulur?',
      'Profil sekmesindeki Hayvanlarım bölümünden yeni hayvan ekleyebilir, tür ve mevcut profil bilgilerini kaydedebilirsiniz.',
    ),
    (
      'Aşı ve veteriner kayıtlarını nereden yönetebilirim?',
      'Sağlık sekmesindeki Aşı Takvimi, Veteriner Geçmişi ve Randevular bölümlerini kullanın. Kayıtlar seçili hayvanla ilişkilendirilir.',
    ),
    (
      'Sağlık belgesi nasıl eklenir?',
      'Sağlık sekmesinde Sağlık Belgeleri bölümünü açıp desteklenen PDF veya görsel dosyayı seçin. Belgeyi doğru hayvana bağladığınızı kontrol edin.',
    ),
    (
      'Hatırlatıcılar nasıl çalışır?',
      'Profil > Hatırlatıcılarım üzerinden hatırlatıcı ekleyin. Cihaz bildirim izni ve Ayarlar bölümündeki ilgili bildirim tercihleri açık olmalıdır.',
    ),
  ];

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  void _submitFeedback() {
    setState(() => _attemptedSubmit = true);
    if (!_formKey.currentState!.validate()) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'İletişim adresi veya gönderim servisi yapılandırılmadığı için geri bildirim gönderilmedi.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Destek')),
      body: SafeArea(
        child: ListView(
          key: const ValueKey('support-scroll-view'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _SettingsSection(
              icon: Icons.menu_book_outlined,
              title: 'Sık sorulan sorular',
              theme: widget.theme,
              children: [
                for (final question in _questions)
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      question.$1,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(question.$2),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 14),
            _SettingsSection(
              icon: Icons.feedback_outlined,
              title: 'Geri bildirim',
              theme: widget.theme,
              children: [
                const Text(
                  'Form alanlarını doldurabilirsiniz. Bu projede geri bildirimi iletecek e-posta adresi veya sunucu yapılandırılmadığından gönderim şu an etkin değildir.',
                ),
                const SizedBox(height: 14),
                Form(
                  key: _formKey,
                  autovalidateMode: _attemptedSubmit
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
                  child: Column(
                    children: [
                      TextFormField(
                        controller: _subjectController,
                        maxLength: 80,
                        decoration: const InputDecoration(
                          labelText: 'Konu',
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Lütfen bir konu girin.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _messageController,
                        minLines: 4,
                        maxLines: 7,
                        maxLength: 1500,
                        decoration: const InputDecoration(
                          labelText: 'Mesaj',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? 'Lütfen mesajınızı yazın.'
                            : null,
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _submitFeedback,
                          icon: const Icon(Icons.send_outlined),
                          label: const Text('Geri bildirim gönder'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _SettingsSection(
              icon: Icons.contact_support_outlined,
              title: 'İletişim',
              theme: widget.theme,
              children: const [
                Text(
                  'Projede doğrulanmış bir destek e-posta adresi veya bağlantısı bulunmuyor. İletişim kanalı yapılandırıldığında bu bölüm güncellenmelidir.',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PrivacyDataScreen extends StatelessWidget {
  const PrivacyDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gizlilik ve Veri')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: const [
            _PrivacyInfoCard(
              icon: Icons.pets_outlined,
              title: 'Hayvan ve bakım bilgileri',
              description: 'Hayvan profilleri ve bakım kayıtları bu cihazda SharedPreferences kullanılarak saklanır. Sağlık kayıtları hayvan kimliğine göre ayrılır.',
            ),
            SizedBox(height: 12),
            _PrivacyInfoCard(
              icon: Icons.folder_open_outlined,
              title: 'Sağlık belgeleri',
              description: 'Belge dosyaları uygulamanın özel dosya alanında, dosya yolu ve belge metaverileri cihazdaki yerel depolamada tutulur.',
            ),
            SizedBox(height: 12),
            _PrivacyInfoCard(
              icon: Icons.cloud_off_outlined,
              title: 'Hesap ve yedekleme',
              description: 'Bu projede kullanıcı hesabı, bulut eşitlemesi veya uygulama içi yedekleme/geri yükleme özelliği bulunmuyor. Uygulamayı kaldırmak yerel verilere erişimi kaybettirebilir.',
            ),
            SizedBox(height: 12),
            _PrivacyInfoCard(
              icon: Icons.delete_outline,
              title: 'Veri silme',
              description: 'Toplu veri silme işlemi sunulmuyor. Sağlık belgelerini veya kayıtları ilgili modülden silerken uygulama içindeki onay adımlarını kullanın.',
            ),
          ],
        ),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  final FurColorTheme theme;

  const AboutScreen({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hakkında')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            _SettingsSection(
              icon: Icons.pets,
              title: 'Patİzi',
              theme: theme,
              children: const [
                _AboutValue(label: 'Sürüm', value: patiliDostlarAppVersion),
                _AboutValue(
                  label: 'Amaç',
                  value: 'Hayvan profillerini, bakım ve sağlık kayıtlarını, belgeleri ve hatırlatıcıları düzenli takip etmeye yardımcı olmak.',
                ),
                _AboutValue(
                  label: 'Teknolojiler',
                  value: 'Flutter ve Dart; yerel kayıtlar için SharedPreferences; cihaz bildirimleri için flutter_local_notifications.',
                ),
                _AboutValue(
                  label: 'Geliştirici',
                  value: 'Geliştirici bilgisi projede tanımlanmamış.',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final FurColorTheme theme;
  final List<Widget> children;

  const _SettingsSection({
    required this.icon,
    required this.title,
    required this.theme,
    required this.children,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: BorderSide(
        color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
      ),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: theme.accentForSurface),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    ),
  );
}

class _PrivacyInfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _PrivacyInfoCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                Text(description),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _AboutValue extends StatelessWidget {
  final String label;
  final String value;

  const _AboutValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 3),
        Text(value),
      ],
    ),
  );
}

class _SettingsError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _SettingsError({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: ListTile(
        title: Text(message),
        trailing: IconButton(
          tooltip: 'Yeniden dene',
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
        ),
      ),
    ),
  );
}
