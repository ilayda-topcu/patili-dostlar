import 'dart:io';

import 'package:flutter/material.dart';

class DashboardPetProfile {
  final String id;
  final String name;
  final String type;
  final String breed;
  final int age;
  final String? gender;
  final String emoji;
  final String? photoPath;
  final String status;
  final String lastWeight;
  final bool selected;
  final Color primary;
  final Color light;
  final Color dark;
  final Color textOnPrimary;

  const DashboardPetProfile({
    required this.id,
    required this.name,
    required this.type,
    required this.breed,
    required this.age,
    required this.emoji,
    required this.status,
    required this.lastWeight,
    required this.selected,
    required this.primary,
    required this.light,
    required this.dark,
    required this.textOnPrimary,
    this.gender,
    this.photoPath,
  });
}

class DashboardReminder {
  final String title;
  final String petName;
  final String petEmoji;
  final String category;
  final DateTime scheduledAt;
  final bool overdue;

  const DashboardReminder({
    required this.title,
    required this.petName,
    required this.petEmoji,
    required this.category,
    required this.scheduledAt,
    required this.overdue,
  });
}

class HomeDashboardWidgets extends StatelessWidget {
  final List<DashboardPetProfile> pets;
  final List<DashboardReminder> reminders;
  final int reminderBadgeCount;
  final Color accent;
  final Color lightAccent;
  final String welcomeTitle;
  final String welcomeMessage;
  final String foodValue;
  final String foodCaption;
  final String waterValue;
  final String waterCaption;
  final String healthValue;
  final String healthCaption;
  final bool healthNeedsAttention;
  final String weightValue;
  final String weightCaption;
  final String weightChange;
  final int recentHealthCount;
  final int completedCareCount;
  final Widget? growthChart;
  final String? dataError;
  final bool loading;
  final Future<void> Function() onRefresh;
  final VoidCallback onOpenReminders;
  final ValueChanged<String> onSelectPet;
  final ValueChanged<String> onOpenPet;
  final VoidCallback onAddPet;
  final VoidCallback onAddFood;
  final VoidCallback onAddWater;
  final VoidCallback onAddWeight;
  final VoidCallback onAddHealth;
  final VoidCallback onOpenStreetFriends;
  final VoidCallback onOpenStatistics;

  const HomeDashboardWidgets({
    super.key,
    required this.pets,
    required this.reminders,
    required this.reminderBadgeCount,
    required this.accent,
    required this.lightAccent,
    required this.welcomeTitle,
    required this.welcomeMessage,
    required this.foodValue,
    required this.foodCaption,
    required this.waterValue,
    required this.waterCaption,
    required this.healthValue,
    required this.healthCaption,
    required this.healthNeedsAttention,
    required this.weightValue,
    required this.weightCaption,
    required this.weightChange,
    required this.recentHealthCount,
    required this.completedCareCount,
    required this.loading,
    required this.onRefresh,
    required this.onOpenReminders,
    required this.onSelectPet,
    required this.onOpenPet,
    required this.onAddPet,
    required this.onAddFood,
    required this.onAddWater,
    required this.onAddWeight,
    required this.onAddHealth,
    required this.onOpenStreetFriends,
    required this.onOpenStatistics,
    this.growthChart,
    this.dataError,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          key: const ValueKey('dashboard-main-scroll'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 124),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        welcomeTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.headlineSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        welcomeMessage,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _ReminderButton(
                  count: reminderBadgeCount,
                  color: accent,
                  onPressed: onOpenReminders,
                ),
              ],
            ),
            if (dataError != null) ...[
              const SizedBox(height: 12),
              _ErrorBanner(message: dataError!),
            ],
            const SizedBox(height: 18),
            _SectionHeading(
              title: 'Dostlarım',
              trailing: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: lightAccent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${pets.length} hayvan',
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            _buildPetProfiles(),
            const SizedBox(height: 16),
            _SectionHeading(
              title: 'Bugünün Bakımı',
              trailing: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
            const SizedBox(height: 8),
            GridView.count(
              key: const ValueKey('dashboard-care-grid'),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.5,
              shrinkWrap: true,
              primary: false,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _DailyCareTile(
                  label: 'Beslenme',
                  value: foodValue,
                  caption: foodCaption,
                  icon: Icons.restaurant_outlined,
                  color: accent,
                ),
                _DailyCareTile(
                  label: 'Su takibi',
                  value: waterValue,
                  caption: waterCaption,
                  icon: Icons.water_drop_outlined,
                  color: const Color(0xFF318C83),
                ),
                _DailyCareTile(
                  label: 'Sağlık',
                  value: healthValue,
                  caption: healthCaption,
                  icon: Icons.health_and_safety_outlined,
                  color: healthNeedsAttention
                      ? const Color(0xFFC65546)
                      : const Color(0xFF4F8868),
                ),
                _DailyCareTile(
                  label: 'Son kilo',
                  value: weightValue,
                  caption: weightCaption,
                  icon: Icons.monitor_weight_outlined,
                  color: const Color(0xFF6C6C9A),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionHeading(
              title: 'Yaklaşan Hatırlatıcılar',
              trailing: TextButton(
                onPressed: onOpenReminders,
                child: const Text('Tümünü gör'),
              ),
            ),
            const SizedBox(height: 6),
            if (reminders.isEmpty)
              _EmptySection(
                message: 'Aktif hatırlatıcı yok.',
                actionLabel: 'Hatırlatıcı ekle',
                onAction: onOpenReminders,
                color: accent,
              )
            else
              ...reminders
                  .take(3)
                  .map(
                    (reminder) => _ReminderTile(
                      reminder: reminder,
                      onTap: onOpenReminders,
                    ),
                  ),
            const SizedBox(height: 16),
            const _SectionHeading(title: 'Hızlı İşlemler'),
            const SizedBox(height: 8),
            GridView.count(
              key: const ValueKey('dashboard-quick-actions-grid'),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.45,
              shrinkWrap: true,
              primary: false,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _QuickActionTile(
                  label: 'Beslenme kaydı',
                  icon: Icons.restaurant_outlined,
                  color: accent,
                  onTap: onAddFood,
                ),
                _QuickActionTile(
                  label: 'Su kaydı',
                  icon: Icons.water_drop_outlined,
                  color: const Color(0xFF318C83),
                  onTap: onAddWater,
                ),
                _QuickActionTile(
                  label: 'Kilo kaydı',
                  icon: Icons.monitor_weight_outlined,
                  color: const Color(0xFF6C6C9A),
                  onTap: onAddWeight,
                ),
                _QuickActionTile(
                  label: 'Sağlık kaydı',
                  icon: Icons.health_and_safety_outlined,
                  color: const Color(0xFFE07B39),
                  onTap: onAddHealth,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStreetFriendsCard(),
            const SizedBox(height: 16),
            _SectionHeading(
              title: 'Sağlık ve Gelişim',
              trailing: TextButton(
                onPressed: onOpenStatistics,
                child: const Text('Tüm istatistikler'),
              ),
            ),
            const SizedBox(height: 8),
            _buildStatisticsCard(),
            if (growthChart != null) ...[
              const SizedBox(height: 12),
              growthChart!,
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPetProfiles() {
    if (pets.isEmpty) {
      return _EmptySection(
        message: 'Henüz hayvan profili eklenmemiş.',
        actionLabel: 'İlk dostunu ekle',
        onAction: onAddPet,
        color: accent,
      );
    }

    final selectedPet = pets.firstWhere(
      (pet) => pet.selected,
      orElse: () => pets.first,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 88,
          child: ListView.separated(
            key: const ValueKey('dashboard-pet-selector'),
            scrollDirection: Axis.horizontal,
            itemCount: pets.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              if (index == pets.length) {
                return _AddPetAvatar(color: accent, onTap: onAddPet);
              }
              final pet = pets[index];
              return _DashboardPetAvatar(
                profile: pet,
                onTap: () => onSelectPet(pet.id),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        _SelectedPetSummary(
          profile: selectedPet,
          onOpen: () => onOpenPet(selectedPet.id),
        ),
      ],
    );
  }

  Widget _buildStreetFriendsCard() => Container(
    key: const ValueKey('dashboard-street-friends-card'),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(
        colors: [accent, Color.lerp(accent, const Color(0xFF285F52), .42)!],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      boxShadow: [
        BoxShadow(
          color: accent.withValues(alpha: .16),
          blurRadius: 16,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .18),
            borderRadius: BorderRadius.circular(15),
          ),
          child: const Icon(Icons.pets_outlined, color: Colors.white, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Sokak Dostları',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Besleme noktalarını keşfet, yapılan yardımları takip et.',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onOpenStreetFriends,
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  backgroundColor: Colors.white.withValues(alpha: .16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                child: const Text('Besleme noktalarını gör'),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        const Icon(Icons.chevron_right, color: Colors.white),
      ],
    ),
  );

  Widget _buildStatisticsCard() => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE9EDE9)),
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatisticValue(
                label: 'Son 30 gün sağlık kaydı',
                value: '$recentHealthCount',
                icon: Icons.medical_information_outlined,
                color: accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatisticValue(
                label: 'Tamamlanan bakım',
                value: '$completedCareCount',
                icon: Icons.task_alt,
                color: const Color(0xFF4F8868),
              ),
            ),
          ],
        ),
        const Divider(height: 24),
        Row(
          children: [
            Icon(Icons.monitor_weight_outlined, color: accent),
            const SizedBox(width: 9),
            const Expanded(child: Text('Kilo değişimi')),
            Text(
              weightChange,
              style: TextStyle(color: accent, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ],
    ),
  );
}

class _ReminderButton extends StatelessWidget {
  final int count;
  final Color color;
  final VoidCallback onPressed;

  const _ReminderButton({
    required this.count,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: count > 0 ? '$count gecikmiş hatırlatıcı' : 'Hatırlatıcılar',
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: Colors.white,
      foregroundColor: color,
      fixedSize: const Size(48, 48),
    ),
    icon: Badge(
      isLabelVisible: count > 0,
      label: Text(count > 9 ? '9+' : '$count'),
      backgroundColor: const Color(0xFFC65546),
      child: const Icon(Icons.notifications_none_rounded),
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SectionHeading({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF2A3731),
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      if (trailing != null) trailing!,
    ],
  );
}

class _DashboardPetAvatar extends StatelessWidget {
  final DashboardPetProfile profile;
  final VoidCallback onTap;

  const _DashboardPetAvatar({required this.profile, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: profile.selected,
    label: '${profile.name}, ${profile.selected ? 'seçili' : 'seç'}',
    child: InkWell(
      key: ValueKey('dashboard-pet-avatar-${profile.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Container(
              width: 62,
              height: 62,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: profile.selected
                    ? profile.primary.withValues(alpha: .13)
                    : Colors.transparent,
                border: Border.all(
                  color: profile.selected
                      ? profile.primary
                      : const Color(0xFFE1E7E2),
                  width: profile.selected ? 2.5 : 1,
                ),
              ),
              child: _PetImage(
                path: profile.photoPath,
                emoji: profile.emoji,
                size: 54,
                color: profile.light,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              profile.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: profile.selected
                    ? profile.dark
                    : const Color(0xFF65716A),
                fontSize: 11,
                fontWeight: profile.selected
                    ? FontWeight.w800
                    : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SelectedPetSummary extends StatelessWidget {
  final DashboardPetProfile profile;
  final VoidCallback onOpen;

  const _SelectedPetSummary({required this.profile, required this.onOpen});

  @override
  Widget build(BuildContext context) => Container(
    key: const ValueKey('dashboard-selected-pet-summary'),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: profile.primary.withValues(alpha: .32)),
      boxShadow: [
        BoxShadow(
          color: profile.primary.withValues(alpha: .07),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            _PetImage(
              path: profile.photoPath,
              emoji: profile.emoji,
              size: 62,
              color: profile.light,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: profile.dark,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${profile.type} · ${profile.breed} · ${profile.age} yaş',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF6D7771),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _PetSummaryValue(
                label: 'Son kilo',
                value: profile.lastWeight,
                icon: Icons.monitor_weight_outlined,
                color: profile.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _PetSummaryValue(
                label: 'Sağlık durumu',
                value: profile.status,
                icon: Icons.health_and_safety_outlined,
                color: profile.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            key: const ValueKey('dashboard-selected-pet-open'),
            onPressed: onOpen,
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: const Text('Profil detayına git'),
            style: FilledButton.styleFrom(
              backgroundColor: profile.primary,
              foregroundColor: profile.textOnPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _PetSummaryValue extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _PetSummaryValue({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: color),
      const SizedBox(width: 6),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF7B857F), fontSize: 10),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF35423A),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _PetImage extends StatelessWidget {
  final String? path;
  final String emoji;
  final double size;
  final Color color;

  const _PetImage({
    required this.path,
    required this.emoji,
    required this.size,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => ClipOval(
    child: Container(
      width: size,
      height: size,
      color: color,
      child: path == null
          ? Center(child: Text(emoji, style: const TextStyle(fontSize: 27)))
          : Image.file(
              File(path!),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Text(emoji, style: const TextStyle(fontSize: 27)),
              ),
            ),
    ),
  );
}

class _AddPetAvatar extends StatelessWidget {
  final Color color;
  final VoidCallback onTap;

  const _AddPetAvatar({required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => InkWell(
    key: const ValueKey('dashboard-add-pet'),
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: SizedBox(
      width: 68,
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: .08),
              border: Border.all(color: color.withValues(alpha: .45)),
            ),
            child: Icon(Icons.add, color: color, size: 28),
          ),
          const SizedBox(height: 5),
          Text(
            'Ekle',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );
}

class _DailyCareTile extends StatelessWidget {
  final String label;
  final String value;
  final String caption;
  final IconData icon;
  final Color color;

  const _DailyCareTile({
    required this.label,
    required this.value,
    required this.caption,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE9EDE9)),
    ),
    child: Row(
      children: [
        Container(
          width: 37,
          height: 37,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF69746E), fontSize: 11),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF87918A), fontSize: 9),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ReminderTile extends StatelessWidget {
  final DashboardReminder reminder;
  final VoidCallback onTap;

  const _ReminderTile({required this.reminder, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = reminder.overdue
        ? const Color(0xFFC65546)
        : const Color(0xFF46866B);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE9EDE9)),
      ),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .1),
          child: Text(reminder.petEmoji),
        ),
        title: Text(
          '${reminder.petName} · ${reminder.title}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        subtitle: Text(
          '${reminder.category} · ${_formatReminderDate(reminder.scheduledAt)}',
          style: TextStyle(color: color, fontSize: 11),
        ),
        trailing: reminder.overdue
            ? Icon(Icons.warning_amber_rounded, color: color)
            : const Icon(Icons.chevron_right, size: 20),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE9EDE9)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF37443D),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _StatisticValue extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatisticValue({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF69746E), fontSize: 10),
            ),
          ],
        ),
      ),
    ],
  );
}

class _EmptySection extends StatelessWidget {
  final String message;
  final String actionLabel;
  final VoidCallback onAction;
  final Color color;

  const _EmptySection({
    required this.message,
    required this.actionLabel,
    required this.onAction,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 350;
      final content = Row(
        children: [
          Icon(Icons.pets_outlined, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      );
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE9EDE9)),
        ),
        child: compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  content,
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: onAction,
                      child: Text(actionLabel),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  Icon(Icons.pets_outlined, color: color),
                  const SizedBox(width: 10),
                  Expanded(child: Text(message)),
                  TextButton(onPressed: onAction, child: Text(actionLabel)),
                ],
              ),
      );
    },
  );
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF1EF),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        const Icon(Icons.error_outline, color: Color(0xFFC65546)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: Color(0xFF873E35), fontSize: 12),
          ),
        ),
      ],
    ),
  );
}

String _formatReminderDate(DateTime date) {
  final now = DateTime.now();
  final dateText =
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}';
  final timeText =
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
  final isToday =
      date.year == now.year && date.month == now.month && date.day == now.day;
  return '${isToday ? 'Bugün' : dateText} · $timeText';
}
