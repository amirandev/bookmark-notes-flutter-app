import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as p;
import '../models/collection.dart';
import '../models/bookmark.dart';
import '../services/metadata_service.dart';

class AddBookmarkSheet extends StatefulWidget {
  final List<Collection> collections;
  final String? initialCollectionId;
  final Bookmark? existing;
  final Function(Bookmark) onAdded;

  const AddBookmarkSheet({
    super.key,
    required this.collections,
    this.initialCollectionId,
    this.existing,
    required this.onAdded,
  });

  @override
  State<AddBookmarkSheet> createState() => _AddBookmarkSheetState();
}

class _AddBookmarkSheetState extends State<AddBookmarkSheet> {
  final _urlController = TextEditingController();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();
  final _uuid = const Uuid();
  final _metadataService = MetadataService();
  final _picker = ImagePicker();

  late String _selectedCollectionId;
  bool _isFetching = false;
  bool _pickingImage = false;
  String? _fetchedImage;
  String? _fetchedFavicon;
  String? _localImagePath;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _selectedCollectionId = e.collectionId;
      _urlController.text = e.url ?? '';
      _titleController.text = e.title;
      _notesController.text = e.notes ?? '';
      _fetchedImage = e.imageUrl;
      _fetchedFavicon = e.faviconUrl;
      _localImagePath = e.localImagePath;
    } else {
      _selectedCollectionId = widget.initialCollectionId ?? widget.collections.first.id;
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _fetchMetadata() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;
    if (!url.startsWith('http://') && !url.startsWith('https://')) return;

    setState(() => _isFetching = true);
    final fullUrl = url.startsWith('http') ? url : 'https://$url';

    final metadata = await _metadataService.fetchMetadata(fullUrl);
    if (metadata != null && mounted) {
      setState(() {
        _fetchedImage = metadata.imageUrl;
        _fetchedFavicon = metadata.faviconUrl;
        _isFetching = false;
      });

      if (_titleController.text.isEmpty && metadata.title.isNotEmpty) {
        _titleController.text = metadata.title;
      }
    } else if (mounted) {
      setState(() => _isFetching = false);
    }
  }

  Future<void> _pickScreenshot() async {
    setState(() => _pickingImage = true);
    final xFile = await _picker.pickImage(source: ImageSource.gallery);
    if (xFile != null) {
      final dir = await getApplicationDocumentsDirectory();
      final screenshotsDir = Directory(p.join(dir.path, 'screenshots'));
      if (!await screenshotsDir.exists()) await screenshotsDir.create();
      final ext = p.extension(xFile.path);
      final dest = p.join(screenshotsDir.path, '${_uuid.v4()}$ext');
      await File(xFile.path).copy(dest);
      if (mounted) setState(() => _localImagePath = dest);
    }
    if (mounted) setState(() => _pickingImage = false);
  }

  void _save() {
    final url = _urlController.text.trim();
    final title = _titleController.text.trim();
    final notes = _notesController.text.trim();

    final hasUrl = url.isNotEmpty;
    final hasImage = _localImagePath != null;
    final hasTitle = title.isNotEmpty;
    final hasNotes = notes.isNotEmpty;

    if (!hasUrl && !hasImage && !hasTitle && !hasNotes) return;

    BookmarkType type;
    if (hasUrl) {
      type = BookmarkType.link;
    } else if (hasImage) {
      type = BookmarkType.screenshot;
    } else {
      type = BookmarkType.text;
    }

    final bookmark = Bookmark(
      id: widget.existing?.id ?? _uuid.v4(),
      collectionId: _selectedCollectionId,
      type: widget.existing?.type ?? type,
      title: title,
      url: hasUrl ? url : null,
      notes: hasNotes ? notes : null,
      imageUrl: hasUrl ? _fetchedImage : widget.existing?.imageUrl,
      faviconUrl: hasUrl ? _fetchedFavicon : widget.existing?.faviconUrl,
      localImagePath: _localImagePath,
      createdAt: widget.existing?.createdAt ?? DateTime.now(),
    );

    widget.onAdded(bookmark);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.fromLTRB(24, 16, 24, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(isEdit ? 'Edit Bookmark' : 'New Bookmark', style: theme.textTheme.titleLarge),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.folder_outlined, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedCollectionId,
                        isExpanded: true,
                        items: widget.collections.map((c) {
                          return DropdownMenuItem(value: c.id, child: Text(c.name));
                        }).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedCollectionId = v);
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: _pickingImage ? null : _pickScreenshot,
              child: Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: _pickingImage
                    ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                    : _localImagePath != null
                        ? Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Image.file(
                                  File(_localImagePath!),
                                  width: double.infinity,
                                  height: 140,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                top: 8,
                                right: 8,
                                child: GestureDetector(
                                  onTap: () => setState(() => _localImagePath = null),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Icon(Icons.close, color: Colors.white, size: 18),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined, size: 36),
                              SizedBox(height: 6),
                              Text('Add screenshot (optional)'),
                            ],
                          ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _urlController,
              decoration: InputDecoration(
                hintText: 'Enter URL (optional)',
                prefixIcon: const Icon(Icons.link),
                suffixIcon: _urlController.text.isNotEmpty
                    ? _isFetching
                        ? const Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : IconButton(
                            icon: const Icon(Icons.search),
                            onPressed: _fetchMetadata,
                          )
                    : null,
              ),
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.next,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'Title (optional)',
                prefixIcon: Icon(Icons.title),
              ),
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                hintText: 'Notes (optional)',
                prefixIcon: Icon(Icons.notes),
              ),
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
            ),
            if (_fetchedImage != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.network(
                  _fetchedImage!,
                  height: 100,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _save,
                icon: Icon(isEdit ? Icons.save : Icons.add),
                label: Text(isEdit ? 'Save Changes' : 'Add Bookmark'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
