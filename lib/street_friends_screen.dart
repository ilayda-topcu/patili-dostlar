import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:path_provider/path_provider.dart';

import 'models/street_feeding_point.dart';
import 'storage/street_feeding_storage.dart';

class StreetFriendsScreen extends StatefulWidget {
  final Color primaryColor;

  const StreetFriendsScreen({super.key, required this.primaryColor});

  @override
  State<StreetFriendsScreen> createState() => _StreetFriendsScreenState();
}

class _StreetFriendsScreenState extends State<StreetFriendsScreen> {
  static const _fallbackCenter = LatLng(39.0, 35.0);
  final MapController _mapController = MapController();
  List<StreetFeedingPoint> _points = [];
  LatLng? _currentLocation;
  bool _loading = true;
  bool _saving = false;
  bool _mapReady = false;
  bool _choosingMapPoint = false;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadPoints();
  }

  Future<void> _loadPoints() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final points = await StreetFeedingStorage.load();
      if (!mounted) return;
      setState(() {
        _points = points;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.toString();
      });
    }
  }

  Future<bool> _savePoints(List<StreetFeedingPoint> updated) async {
    if (_saving) {
      _showMessage('Devam eden kayıt tamamlanınca tekrar deneyin.');
      return false;
    }
    setState(() => _saving = true);
    try {
      await StreetFeedingStorage.save(updated);
      if (!mounted) return false;
      setState(() {
        _points = updated;
        _saving = false;
      });
      return true;
    } catch (error) {
      if (!mounted) return false;
      setState(() => _saving = false);
      _showMessage('Kayıt saklanamadı: $error');
      return false;
    }
  }

  Future<void> _openPointForm({
    StreetFeedingPoint? point,
    LatLng? coordinates,
  }) async {
    final result = await Navigator.of(context).push<StreetFeedingPoint>(
      MaterialPageRoute(
        builder: (_) => _StreetFeedingPointForm(
          primaryColor: widget.primaryColor,
          initialPoint: point,
          initialCoordinates: coordinates,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final index = _points.indexWhere((item) => item.id == result.id);
    final oldPhotoPath = index == -1 ? null : _points[index].photoPath;
    final updated = [..._points];
    if (index == -1) {
      updated.insert(0, result);
    } else {
      updated[index] = result;
    }
    final saved = await _savePoints(updated);
    if (!saved) {
      if (result.photoPath != oldPhotoPath) {
        await _removePointPhoto(result.photoPath);
      }
      return;
    }
    if (index >= 0 && result.photoPath != oldPhotoPath) {
      await _removePointPhoto(oldPhotoPath);
    }
    if (coordinates != null && _mapReady) {
      _mapController.move(coordinates, 15);
    }
  }

  Future<void> _deletePoint(StreetFeedingPoint point) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Besleme noktasını sil?'),
        content: Text('"${point.name}" ve bakım geçmişi silinecek.'),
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
    if (confirmed != true) return;

    final saved = await _savePoints(
      _points.where((item) => item.id != point.id).toList(),
    );
    if (saved) {
      await _removePointPhoto(point.photoPath);
    }
  }

  Future<void> _removePointPhoto(String? path) async {
    try {
      await StreetPointPhotoStorage.removeManaged(path);
    } catch (error) {
      _showMessage('Fotoğraf dosyası silinemedi: $error');
    }
  }

  Future<void> _addCareLog(StreetFeedingPoint point) async {
    final type = await showModalBottomSheet<StreetCareType>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: StreetCareType.values
              .map(
                (value) => ListTile(
                  leading: Icon(_careIcon(value), color: widget.primaryColor),
                  title: Text(value.label),
                  onTap: () => Navigator.pop(sheetContext, value),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (type == null || !mounted) return;

    final noteController = TextEditingController();
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(type.label),
        content: TextField(
          controller: noteController,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Açıklama (isteğe bağlı)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, noteController.text),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    noteController.dispose();
    if (note == null || !mounted) return;

    final now = DateTime.now();
    final entry = StreetCareLog(
      id: 'care_${now.microsecondsSinceEpoch}',
      type: type,
      occurredAt: now,
      note: note.trim(),
    );
    final updatedPoint = point.copyWith(
      history: [...point.history, entry],
      lastFoodAt: type == StreetCareType.food ? now : null,
      lastWaterAt: type == StreetCareType.water ? now : null,
      needsWater: type == StreetCareType.water ? false : null,
    );
    final updated = _points
        .map((item) => item.id == point.id ? updatedPoint : item)
        .toList();
    await _savePoints(updated);
  }

  Future<void> _requestCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showMessage('Konum servisleri kapalı. Cihaz ayarlarından açın.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _showMessage('Yakındaki noktalar için konum izni gerekiyor.');
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _showMessage(
          'Konum izni ayarlardan kapatılmış. İzin vererek tekrar deneyin.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      final location = LatLng(position.latitude, position.longitude);
      setState(() => _currentLocation = location);
      if (_mapReady) _mapController.move(location, 14);
    } catch (error) {
      _showMessage('Konum alınamadı: $error');
    }
  }

  void _onMapTap(LatLng coordinates) {
    if (!_choosingMapPoint) return;
    setState(() => _choosingMapPoint = false);
    _openPointForm(coordinates: coordinates);
  }

  Future<void> _showPointDetails(StreetFeedingPoint point) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  point.name,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(point.address.isEmpty ? point.animalType : point.address),
                const SizedBox(height: 6),
                Text(
                  '${point.latitude.toStringAsFixed(5)}, '
                  '${point.longitude.toStringAsFixed(5)} • ${point.animalType}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                if (point.volunteerNote.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(point.volunteerNote),
                ],
                const SizedBox(height: 14),
                Text(
                  'Bakım geçmişi',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (point.history.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Henüz bakım kaydı yok.'),
                  )
                else
                  ...point.history.reversed
                      .take(5)
                      .map(
                        (entry) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(
                            _careIcon(entry.type),
                            color: widget.primaryColor,
                          ),
                          title: Text(entry.type.label),
                          subtitle: Text(
                            '${_formatDateTime(entry.occurredAt)}'
                            '${entry.note.isEmpty ? '' : ' • ${entry.note}'}',
                          ),
                        ),
                      ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _openPointForm(point: point);
                      },
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Düzenle'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _addCareLog(point);
                      },
                      icon: const Icon(Icons.add_task),
                      label: const Text('Bakım kaydı'),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        _deletePoint(point);
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Sil'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<StreetFeedingPoint> get _orderedPoints {
    final points = [..._points];
    final location = _currentLocation;
    if (location != null) {
      points.sort(
        (a, b) =>
            Geolocator.distanceBetween(
              location.latitude,
              location.longitude,
              a.latitude,
              a.longitude,
            ).compareTo(
              Geolocator.distanceBetween(
                location.latitude,
                location.longitude,
                b.latitude,
                b.longitude,
              ),
            ),
      );
    }
    return points;
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final todayFoodLogs = _points
        .expand((point) => point.history)
        .where(
          (entry) =>
              entry.type == StreetCareType.food &&
              entry.occurredAt.year == today.year &&
              entry.occurredAt.month == today.month &&
              entry.occurredAt.day == today.day,
        )
        .length;
    final waterNeedCount = _points.where((point) => point.needsWater).length;

    return Scaffold(
      backgroundColor: const Color(0xFFFDF6F2),
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _loadError != null
            ? _buildLoadError()
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 112),
                    sliver: SliverList.list(
                      children: [
                        _buildHeader(context),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _SummaryCard(
                                label: 'Besleme noktası',
                                value: '${_points.length}',
                                icon: Icons.place_outlined,
                                color: widget.primaryColor,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _SummaryCard(
                                label: 'Bugün mama',
                                value: '$todayFoodLogs',
                                icon: Icons.restaurant_outlined,
                                color: const Color(0xFF46866B),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _SummaryCard(
                                label: 'Su ihtiyacı',
                                value: '$waterNeedCount',
                                icon: Icons.water_drop_outlined,
                                color: const Color(0xFFDB8A3B),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),
                        _buildSectionTitle(
                          context,
                          'Yakındaki besleme noktaları',
                          trailing: _currentLocation == null
                              ? 'Konum kapalı'
                              : 'En yakından',
                        ),
                        const SizedBox(height: 12),
                        _buildMap(),
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text(
                            'Harita için internet gerekir. '
                            '© OpenStreetMap contributors',
                            style: TextStyle(
                              color: Color(0xFF78837D),
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        _buildSectionTitle(
                          context,
                          'Kayıtlı noktalar',
                          trailing: '${_points.length} nokta',
                        ),
                        const SizedBox(height: 12),
                        if (_points.isEmpty)
                          _buildEmptyState()
                        else
                          ..._orderedPoints.map(_buildPointCard),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      floatingActionButton: _loadError == null && !_loading
          ? FloatingActionButton.extended(
              onPressed: _saving ? null : () => _openPointForm(),
              backgroundColor: widget.primaryColor,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Nokta ekle'),
            )
          : null,
    );
  }

  Widget _buildHeader(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sokak Dostları',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: const Color(0xFF23332D),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Mahallendeki bakım ve besleme noktaları',
              style: TextStyle(color: Color(0xFF68756E)),
            ),
          ],
        ),
      ),
      IconButton.filledTonal(
        tooltip: 'Konumumu göster',
        onPressed: _requestCurrentLocation,
        icon: const Icon(Icons.my_location),
      ),
    ],
  );

  Widget _buildSectionTitle(
    BuildContext context,
    String title, {
    String? trailing,
  }) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: const Color(0xFF283831),
          ),
        ),
      ),
      if (trailing != null)
        Text(
          trailing,
          style: const TextStyle(fontSize: 12, color: Color(0xFF78837D)),
        ),
    ],
  );

  Widget _buildMap() => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: SizedBox(
      height: 230,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _currentLocation ?? _fallbackCenter,
              initialZoom: _currentLocation == null ? 5.5 : 13,
              onMapReady: () {
                _mapReady = true;
                if (_currentLocation != null) {
                  _mapController.move(_currentLocation!, 14);
                }
              },
              onTap: (_, coordinates) => _onMapTap(coordinates),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.patili_dostlar',
              ),
              MarkerLayer(
                markers: [
                  for (final point in _points)
                    Marker(
                      point: LatLng(point.latitude, point.longitude),
                      width: 44,
                      height: 52,
                      child: GestureDetector(
                        onTap: () => _showPointDetails(point),
                        child: Icon(
                          Icons.location_on,
                          size: 42,
                          color: point.needsWater
                              ? const Color(0xFFE18B35)
                              : widget.primaryColor,
                          shadows: const [
                            Shadow(color: Colors.white, blurRadius: 3),
                          ],
                        ),
                      ),
                    ),
                  if (_currentLocation != null)
                    Marker(
                      point: _currentLocation!,
                      width: 24,
                      height: 24,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 5),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              ExpandableAttributionLayer(
                expandedBuilder: (_) =>
                    const Text('© OpenStreetMap contributors'),
              ),
            ],
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Column(
              children: [
                Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: IconButton(
                    tooltip: _choosingMapPoint
                        ? 'Haritadan seçimden vazgeç'
                        : 'Haritadan nokta ekle',
                    onPressed: () =>
                        setState(() => _choosingMapPoint = !_choosingMapPoint),
                    icon: Icon(
                      _choosingMapPoint ? Icons.close : Icons.add_location_alt,
                      color: widget.primaryColor,
                    ),
                  ),
                ),
                if (_choosingMapPoint)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text(
                      'Haritaya dokunun',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _buildPointCard(StreetFeedingPoint point) {
    final distance = _currentLocation == null
        ? null
        : Geolocator.distanceBetween(
            _currentLocation!.latitude,
            _currentLocation!.longitude,
            point.latitude,
            point.longitude,
          );
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE8ECE8)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showPointDetails(point),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              _PointPhoto(path: point.photoPath, size: 58),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      point.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      point.address.isEmpty ? point.animalType : point.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFF68756E),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        _PointMeta(
                          icon: Icons.restaurant,
                          text: point.lastFoodAt == null
                              ? 'Mama kaydı yok'
                              : 'Mama ${_formatDateTime(point.lastFoodAt!)}',
                        ),
                        _PointMeta(
                          icon: Icons.water_drop_outlined,
                          text: point.needsWater
                              ? 'Su gerekli'
                              : point.lastWaterAt == null
                              ? 'Su kaydı yok'
                              : 'Su ${_formatDateTime(point.lastWaterAt!)}',
                          alert: point.needsWater,
                        ),
                        if (distance != null)
                          _PointMeta(
                            icon: Icons.near_me_outlined,
                            text: _formatDistance(distance),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Nokta işlemleri',
                onSelected: (action) {
                  if (action == 'edit') _openPointForm(point: point);
                  if (action == 'log') _addCareLog(point);
                  if (action == 'delete') _deletePoint(point);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'log', child: Text('Bakım kaydı ekle')),
                  PopupMenuItem(value: 'edit', child: Text('Düzenle')),
                  PopupMenuItem(value: 'delete', child: Text('Sil')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFFE8ECE8)),
    ),
    child: const Column(
      children: [
        Icon(Icons.pets_outlined, size: 34, color: Color(0xFF56846C)),
        SizedBox(height: 8),
        Text(
          'Henüz besleme noktası yok',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        SizedBox(height: 4),
        Text(
          'Mahallendeki ilk noktayı ekleyerek başlayabilirsin.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF68756E), fontSize: 12),
        ),
      ],
    ),
  );

  Widget _buildLoadError() => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 40, color: Colors.redAccent),
          const SizedBox(height: 12),
          const Text(
            'Besleme kayıtları yüklenemedi',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(_loadError!, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _loadPoints,
            icon: const Icon(Icons.refresh),
            label: const Text('Yeniden dene'),
          ),
        ],
      ),
    ),
  );
}

class _StreetFeedingPointForm extends StatefulWidget {
  final Color primaryColor;
  final StreetFeedingPoint? initialPoint;
  final LatLng? initialCoordinates;

  const _StreetFeedingPointForm({
    required this.primaryColor,
    this.initialPoint,
    this.initialCoordinates,
  });

  @override
  State<_StreetFeedingPointForm> createState() =>
      _StreetFeedingPointFormState();
}

class _StreetFeedingPointFormState extends State<_StreetFeedingPointForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;
  late final TextEditingController _addressController;
  late final TextEditingController _noteController;
  late String _animalType;
  late bool _needsWater;
  String? _photoPath;
  XFile? _selectedPhoto;
  bool _removePhoto = false;
  bool _saving = false;

  static const _animalTypes = [
    'Kedi',
    'Köpek',
    'Kedi ve köpek',
    'Kuş',
    'Diğer',
  ];

  @override
  void initState() {
    super.initState();
    final point = widget.initialPoint;
    final coordinates = widget.initialCoordinates;
    _nameController = TextEditingController(text: point?.name ?? '');
    _latitudeController = TextEditingController(
      text:
          (point?.latitude ?? coordinates?.latitude)?.toStringAsFixed(6) ?? '',
    );
    _longitudeController = TextEditingController(
      text:
          (point?.longitude ?? coordinates?.longitude)?.toStringAsFixed(6) ??
          '',
    );
    _addressController = TextEditingController(text: point?.address ?? '');
    _noteController = TextEditingController(text: point?.volunteerNote ?? '');
    _animalType = point?.animalType ?? _animalTypes.first;
    _needsWater = point?.needsWater ?? false;
    _photoPath = point?.photoPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    _addressController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeriden seç'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Fotoğraf çek'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;

    try {
      final photo = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (photo == null || !mounted) return;
      setState(() {
        _selectedPhoto = photo;
        _photoPath = photo.path;
        _removePhoto = false;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Fotoğraf seçilemedi: $error')));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    setState(() => _saving = true);
    try {
      final existing = widget.initialPoint;
      final id =
          existing?.id ??
          'feeding_${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}';
      String? photoPath = _removePhoto ? null : existing?.photoPath;
      if (_selectedPhoto != null) {
        photoPath = await StreetPointPhotoStorage.save(
          File(_selectedPhoto!.path),
          pointId: id,
        );
      }

      final point = StreetFeedingPoint(
        id: id,
        name: _nameController.text.trim(),
        latitude: double.parse(_latitudeController.text.trim()),
        longitude: double.parse(_longitudeController.text.trim()),
        address: _addressController.text.trim(),
        animalType: _animalType,
        lastFoodAt: existing?.lastFoodAt,
        lastWaterAt: existing?.lastWaterAt,
        needsWater: _needsWater,
        volunteerNote: _noteController.text.trim(),
        photoPath: photoPath,
        history: existing?.history ?? const [],
      );
      if (!mounted) return;
      Navigator.of(context).pop(point);
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Besleme noktası kaydedilemedi: $error')),
      );
    }
  }

  String? _validateCoordinate(String? value, double min, double max) {
    final number = double.tryParse(value?.trim() ?? '');
    if (number == null || !number.isFinite || number < min || number > max) {
      return 'Geçerli bir koordinat girin';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.initialPoint != null;
    return Scaffold(
      backgroundColor: const Color(0xFFFDF6F2),
      appBar: AppBar(
        title: Text(isEditing ? 'Noktayı düzenle' : 'Besleme noktası ekle'),
        backgroundColor: const Color(0xFFFDF6F2),
        actions: [
          TextButton(
            onPressed: _saving ? null : _submit,
            child: const Text('Kaydet'),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nokta adı',
                prefixIcon: Icon(Icons.place_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nokta adını girin'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _animalType,
              decoration: const InputDecoration(
                labelText: 'Hayvan türü',
                prefixIcon: Icon(Icons.pets_outlined),
                border: OutlineInputBorder(),
              ),
              items: _animalTypes
                  .map(
                    (type) => DropdownMenuItem(value: type, child: Text(type)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _animalType = value);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _addressController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Adres veya konum açıklaması',
                prefixIcon: Icon(Icons.signpost_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latitudeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Enlem',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => _validateCoordinate(value, -90, 90),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _longitudeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Boylam',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) => _validateCoordinate(value, -180, 180),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _needsWater,
              activeTrackColor: widget.primaryColor,
              title: const Text('Bu noktada su ihtiyacı var'),
              secondary: const Icon(Icons.water_drop_outlined),
              onChanged: (value) => setState(() => _needsWater = value),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _noteController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Gönüllü açıklaması',
                alignLabelWithHint: true,
                prefixIcon: Icon(Icons.notes_outlined),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            _PointPhoto(path: _photoPath, size: 150),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _choosePhoto,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(
                    _photoPath == null ? 'Fotoğraf ekle' : 'Değiştir',
                  ),
                ),
                if (_photoPath != null)
                  TextButton.icon(
                    onPressed: () => setState(() {
                      _selectedPhoto = null;
                      _photoPath = null;
                      _removePhoto = true;
                    }),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Kaldır'),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                backgroundColor: widget.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                isEditing ? 'Değişiklikleri kaydet' : 'Noktayı kaydet',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class StreetPointPhotoStorage {
  static const _directoryName = 'street_feeding_photos';

  static Future<String> save(File source, {required String pointId}) async {
    final support = await getApplicationSupportDirectory();
    final directory = Directory(
      '${support.path}${Platform.pathSeparator}$_directoryName',
    );
    await directory.create(recursive: true);
    final extension = source.path.split('.').last.toLowerCase();
    final safeExtension = RegExp(r'^[a-z0-9]{1,8}$').hasMatch(extension)
        ? extension
        : 'jpg';
    final safeId = pointId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final file = File(
      '${directory.path}${Platform.pathSeparator}'
      '${safeId}_${DateTime.now().microsecondsSinceEpoch}.$safeExtension',
    );
    return (await source.copy(file.path)).path;
  }

  static Future<void> removeManaged(String? path) async {
    if (path == null || path.trim().isEmpty) return;
    final support = await getApplicationSupportDirectory();
    final directory = Directory(
      '${support.path}${Platform.pathSeparator}$_directoryName',
    );
    final target = File(path).absolute;
    final root = '${directory.absolute.path}${Platform.pathSeparator}';
    if (!target.path.startsWith(root) || await target.exists() == false) return;
    await target.delete();
  }
}

class _SummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(10, 12, 8, 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE8ECE8)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            height: 1,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10, color: Color(0xFF68756E)),
        ),
      ],
    ),
  );
}

class _PointPhoto extends StatelessWidget {
  final String? path;
  final double size;

  const _PointPhoto({required this.path, required this.size});

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Container(
      width: size,
      height: size,
      color: const Color(0xFFEAF1EB),
      child: path == null
          ? const Icon(Icons.pets_outlined, color: Color(0xFF65836C))
          : Image.file(
              File(path!),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.broken_image_outlined,
                color: Color(0xFF65836C),
              ),
            ),
    ),
  );
}

class _PointMeta extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool alert;

  const _PointMeta({
    required this.icon,
    required this.text,
    this.alert = false,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        size: 13,
        color: alert ? const Color(0xFFD5792D) : const Color(0xFF77827B),
      ),
      const SizedBox(width: 4),
      Text(
        text,
        style: TextStyle(
          fontSize: 10,
          color: alert ? const Color(0xFFD5792D) : const Color(0xFF68756E),
          fontWeight: alert ? FontWeight.w700 : FontWeight.normal,
        ),
      ),
    ],
  );
}

IconData _careIcon(StreetCareType type) => switch (type) {
  StreetCareType.food => Icons.restaurant_outlined,
  StreetCareType.water => Icons.water_drop_outlined,
  StreetCareType.healthObservation => Icons.health_and_safety_outlined,
  StreetCareType.veterinarySupport => Icons.local_hospital_outlined,
  StreetCareType.note => Icons.notes_outlined,
};

String _formatDateTime(DateTime dateTime) {
  String twoDigits(int value) => value.toString().padLeft(2, '0');
  return '${twoDigits(dateTime.day)}.${twoDigits(dateTime.month)} '
      '${twoDigits(dateTime.hour)}:${twoDigits(dateTime.minute)}';
}

String _formatDistance(double meters) => meters >= 1000
    ? '${(meters / 1000).toStringAsFixed(1)} km'
    : '${meters.round()} m';
