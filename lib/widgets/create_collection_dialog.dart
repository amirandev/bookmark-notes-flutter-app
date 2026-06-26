import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'package:path/path.dart' as p;
import '../models/collection.dart';
import '../utils/icon_utils.dart';

class CreateCollectionDialog extends StatefulWidget {
  final Function(Collection) onCreated;

  const CreateCollectionDialog({super.key, required this.onCreated});

  @override
  State<CreateCollectionDialog> createState() => _CreateCollectionDialogState();
}

class _CreateCollectionDialogState extends State<CreateCollectionDialog> {
  final _nameController = TextEditingController();
  final _uuid = const Uuid();
  final _picker = ImagePicker();
  String _selectedIcon = 'bookmark';
  String? _coverImagePath;
  bool _picking = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    setState(() => _picking = true);
    final xFile = await _picker.pickImage(source: ImageSource.gallery);
    if (xFile != null) {
      final dir = await getApplicationDocumentsDirectory();
      final coversDir = Directory(p.join(dir.path, 'covers'));
      if (!await coversDir.exists()) await coversDir.create();
      final ext = p.extension(xFile.path);
      final dest = p.join(coversDir.path, '${_uuid.v4()}$ext');
      await File(xFile.path).copy(dest);
      if (mounted) setState(() => _coverImagePath = dest);
    }
    if (mounted) setState(() => _picking = false);
  }

  void _removeImage() {
    setState(() => _coverImagePath = null);
  }

  void _create() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final collection = Collection(
      id: _uuid.v4(),
      name: name,
      icon: _selectedIcon,
      coverImage: _coverImagePath,
      createdAt: DateTime.now(),
    );

    widget.onCreated(collection);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New Collection', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Create a collection to organize your bookmarks',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Collection name',
                prefixIcon: Icon(Icons.folder_outlined),
              ),
              textCapitalization: TextCapitalization.sentences,
              onSubmitted: (_) => _create(),
            ),
            const SizedBox(height: 16),
            Text('Icon', style: theme.textTheme.labelLarge),
            const SizedBox(height: 10),
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: IconUtils.iconNames.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final name = IconUtils.iconNames[index];
                  final iconData = IconUtils.resolve(name);
                  final isSelected = _selectedIcon == name;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedIcon = name),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? theme.colorScheme.primary
                            : theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                        border: isSelected
                            ? Border.all(color: theme.colorScheme.primary, width: 0)
                            : Border.all(color: Colors.transparent),
                      ),
                      child: Icon(
                        iconData,
                        color: isSelected ? Colors.white : theme.colorScheme.onSurfaceVariant,
                        size: 24,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Cover Image', style: theme.textTheme.labelLarge),
                const Spacer(),
                if (_coverImagePath != null)
                  TextButton.icon(
                    onPressed: _removeImage,
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Remove'),
                    style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _picking ? null : _pickImage,
              child: Container(
                height: 120,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.colorScheme.outlineVariant,
                    width: 1,
                  ),
                ),
                child: _picking
                    ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
                    : _coverImagePath != null
                        ? Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: Image.file(
                                  File(_coverImagePath!),
                                  width: double.infinity,
                                  height: 120,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(11),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.transparent,
                                      Colors.black.withValues(alpha: 0.4),
                                    ],
                                  ),
                                ),
                              ),
                              const Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.edit, color: Colors.white, size: 18),
                                    SizedBox(width: 6),
                                    Text(
                                      'Change cover',
                                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          )
                        : const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.add_photo_alternate_outlined, size: 32),
                              SizedBox(height: 4),
                              Text('Tap to add cover image'),
                            ],
                          ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _nameController.text.trim().isEmpty ? null : _create,
                child: const Text('Create Collection'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
