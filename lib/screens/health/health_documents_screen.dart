import 'dart:io';

import 'package:flutter/material.dart';
import 'package:patili_dostlar/main.dart';
import 'package:patili_dostlar/models/health/health_document.dart';
import 'package:patili_dostlar/services/health_document_storage_service.dart';

import 'document_preview_screen.dart';

class HealthDocumentsScreen extends StatefulWidget {
  final Pet pet;
  final FurColorTheme theme;

  const HealthDocumentsScreen({
    super.key,
    required this.pet,
    required this.theme,
  });

  @override
  State<HealthDocumentsScreen> createState() => _HealthDocumentsScreenState();
}

class _HealthDocumentsScreenState extends State<HealthDocumentsScreen> {
  List<HealthDocument> _documents = [];
  bool _loading = true;
  String _search = '';
  HealthDocumentCategory? _category;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final documents = await HealthDocumentStorageService.loadForPet(
        widget.pet.id,
      );
      if (!mounted) return;
      setState(() {
        _documents = documents;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<HealthDocument> get _filtered {
    final search = _search.trim().toLowerCase();
    final documents = _documents.where((document) {
      final matchesCategory =
          _category == null || document.category == _category;
      final matchesSearch =
          search.isEmpty || document.name.toLowerCase().contains(search);
      return matchesCategory && matchesSearch;
    }).toList();
    documents.sort(
      (left, right) => right.documentDate.compareTo(left.documentDate),
    );
    return documents;
  }

  Future<void> _addDocument() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();
    var category = HealthDocumentCategory.other;
    var documentDate = DateTime.now();
    var selectingFile = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Sağlık belgesi ekle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Belge adı'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<HealthDocumentCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: HealthDocumentCategory.values
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => category = value);
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Belge tarihi'),
                  subtitle: Text(_formatDate(documentDate)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: documentDate,
                      firstDate: DateTime(1990),
                      lastDate: DateTime(2040),
                    );
                    if (picked != null) {
                      setDialogState(() => documentDate = picked);
                    }
                  },
                ),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: selectingFile
                  ? null
                  : () async {
                      final name = nameController.text.trim();
                      if (name.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Belge adı boş olamaz.'),
                          ),
                        );
                        return;
                      }
                      setDialogState(() => selectingFile = true);
                      try {
                        final document =
                            await HealthDocumentStorageService.pickAndStore(
                              petId: widget.pet.id,
                              name: name,
                              category: category,
                              documentDate: documentDate,
                              description: descriptionController.text,
                            );
                        if (!mounted) return;
                        if (document != null) {
                          Navigator.pop(dialogContext);
                          await _load();
                        }
                      } on HealthDocumentStorageException catch (error) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(error.message)));
                      } catch (_) {
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Belge eklenirken beklenmeyen bir hata oluştu.',
                            ),
                          ),
                        );
                      } finally {
                        if (mounted) {
                          setDialogState(() => selectingFile = false);
                        }
                      }
                    },
              child: selectingFile
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Dosya seç'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    descriptionController.dispose();
  }

  Future<void> _editDocument(HealthDocument document) async {
    final nameController = TextEditingController(text: document.name);
    final descriptionController = TextEditingController(
      text: document.description,
    );
    var category = document.category;
    var documentDate = document.documentDate;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Belgeyi düzenle'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Belge adı'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<HealthDocumentCategory>(
                  initialValue: category,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: HealthDocumentCategory.values
                      .map(
                        (item) => DropdownMenuItem(
                          value: item,
                          child: Text(item.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => category = value);
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Belge tarihi'),
                  subtitle: Text(_formatDate(documentDate)),
                  trailing: const Icon(Icons.calendar_month),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: documentDate,
                      firstDate: DateTime(1990),
                      lastDate: DateTime(2040),
                    );
                    if (picked != null) {
                      setDialogState(() => documentDate = picked);
                    }
                  },
                ),
                TextField(
                  controller: descriptionController,
                  decoration: const InputDecoration(labelText: 'Açıklama'),
                  maxLines: 3,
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
    if (confirmed != true) {
      nameController.dispose();
      descriptionController.dispose();
      return;
    }
    final name = nameController.text.trim();
    if (name.isEmpty) {
      nameController.dispose();
      descriptionController.dispose();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Belge adı boş olamaz.')));
      return;
    }
    await HealthDocumentStorageService.updateDocument(
      document.copyWith(
        name: name,
        category: category,
        documentDate: documentDate,
        description: descriptionController.text.trim(),
      ),
    );
    nameController.dispose();
    descriptionController.dispose();
    await _load();
  }

  Future<void> _deleteDocument(HealthDocument document) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Belgeyi sil'),
        content: Text('${document.name} belgesini silmek istiyor musunuz?'),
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
    if (confirmed != true) return;
    await HealthDocumentStorageService.deleteDocument(widget.pet.id, document);
    await _load();
  }

  Future<void> _openPreview(HealthDocument document) async {
    if (!await HealthDocumentStorageService.fileExists(document)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Belge dosyası bulunamadı veya taşınmış.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            DocumentPreviewScreen(document: document, theme: widget.theme),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sağlık Belgeleri'),
        foregroundColor: widget.theme.textOnPrimary,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: widget.theme.appBarGradient),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addDocument,
        backgroundColor: widget.theme.accentForSurface,
        foregroundColor: widget.theme.textOnPrimary,
        icon: const Icon(Icons.add),
        label: const Text('Belge ekle'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            TextField(
              onChanged: (value) => setState(() => _search = value),
              decoration: InputDecoration(
                hintText: 'Belge adı ara',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CategoryChip(
                    label: 'Tümü',
                    selected: _category == null,
                    color: widget.theme.accentForSurface,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final category in HealthDocumentCategory.values)
                    _CategoryChip(
                      label: category.label,
                      selected: _category == category,
                      color: widget.theme.accentForSurface,
                      onTap: () => setState(() => _category = category),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filtered.isEmpty)
              _EmptyDocuments(theme: widget.theme)
            else
              ...filtered.map(
                (document) => _DocumentCard(
                  document: document,
                  theme: widget.theme,
                  onOpen: () => _openPreview(document),
                  onEdit: () => _editDocument(document),
                  onDelete: () => _deleteDocument(document),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      selectedColor: color.withValues(alpha: .15),
      side: BorderSide(color: selected ? color : const Color(0xFFE0E6E1)),
      onSelected: (_) => onTap(),
    ),
  );
}

class _DocumentCard extends StatelessWidget {
  final HealthDocument document;
  final FurColorTheme theme;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _DocumentCard({
    required this.document,
    required this.theme,
    required this.onOpen,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final file = File(document.filePath);
    final canPreviewImage = document.isImage && file.existsSync();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.primary.withValues(alpha: .12)),
      ),
      child: ListTile(
        onTap: onOpen,
        contentPadding: const EdgeInsets.all(12),
        leading: canPreviewImage
            ? ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  file,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      _DocumentIcon(document: document, theme: theme),
                ),
              )
            : _DocumentIcon(document: document, theme: theme),
        title: Text(
          document.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${document.category.label} · ${_formatDate(document.documentDate)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12),
          ),
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') {
              onEdit();
            } else if (value == 'delete') {
              onDelete();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Düzenle')),
            PopupMenuItem(value: 'delete', child: Text('Sil')),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.'
      '${date.month.toString().padLeft(2, '0')}.${date.year}';
}

class _DocumentIcon extends StatelessWidget {
  final HealthDocument document;
  final FurColorTheme theme;

  const _DocumentIcon({required this.document, required this.theme});

  @override
  Widget build(BuildContext context) => Container(
    width: 54,
    height: 54,
    decoration: BoxDecoration(
      color: theme.light,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(
      document.isPdf ? Icons.picture_as_pdf_outlined : Icons.image_outlined,
      color: theme.accentForSurface,
      size: 28,
    ),
  );
}

class _EmptyDocuments extends StatelessWidget {
  final FurColorTheme theme;

  const _EmptyDocuments({required this.theme});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      children: [
        Icon(
          Icons.folder_open_outlined,
          size: 42,
          color: theme.accentForSurface,
        ),
        const SizedBox(height: 12),
        const Text(
          'Henüz sağlık belgesi bulunmuyor.',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        const Text(
          'Yeni belge eklemek için sağ alttaki butonu kullanın.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ],
    ),
  );
}
