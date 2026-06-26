import 'package:flutter/material.dart';
import '../models/collection.dart';
import '../models/bookmark.dart';
import '../widgets/bookmark_card.dart';
import '../widgets/add_bookmark_sheet.dart';

class CollectionDetailScreen extends StatefulWidget {
  final Collection collection;
  final List<Collection> collections;
  final List<Bookmark> bookmarks;
  final Function(Bookmark) onBookmarkAdded;
  final Function(Bookmark) onBookmarkDeleted;

  const CollectionDetailScreen({
    super.key,
    required this.collection,
    required this.collections,
    required this.bookmarks,
    required this.onBookmarkAdded,
    required this.onBookmarkDeleted,
  });

  @override
  State<CollectionDetailScreen> createState() => _CollectionDetailScreenState();
}

class _CollectionDetailScreenState extends State<CollectionDetailScreen> {
  late List<Bookmark> _bookmarks;

  @override
  void initState() {
    super.initState();
    _bookmarks = List.from(widget.bookmarks);
  }

  void _addBookmark() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddBookmarkSheet(
        collections: widget.collections,
        initialCollectionId: widget.collection.id,
        onAdded: (bookmark) {
          setState(() => _bookmarks.add(bookmark));
          widget.onBookmarkAdded(bookmark);
        },
      ),
    );
  }

  void _deleteBookmark(Bookmark bookmark) {
    setState(() => _bookmarks.removeWhere((b) => b.id == bookmark.id));
    widget.onBookmarkDeleted(bookmark);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(widget.collection.name),
        actions: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'delete_all') {
                _deleteAll();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'delete_all', child: Text('Delete all bookmarks')),
            ],
          ),
        ],
      ),
      body: _bookmarks.isEmpty
          ? _buildEmptyState(theme)
          : _buildList(theme),
      floatingActionButton: FloatingActionButton(
        onPressed: _addBookmark,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(Icons.bookmark_add, size: 36, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text('No bookmarks yet', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Tap + to add your first bookmark\nor note to this collection',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(ThemeData theme) {
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: _bookmarks.length,
      itemBuilder: (context, index) {
        final bookmark = _bookmarks[index];
        final linkBookmarks = _bookmarks.where((b) => b.type == BookmarkType.link).length;
        final textBookmarks = _bookmarks.where((b) => b.type == BookmarkType.text).length;
        final screenshotBookmarks = _bookmarks.where((b) => b.type == BookmarkType.screenshot).length;

        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _StatBadge(
                        icon: Icons.link,
                        label: '$linkBookmarks links',
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      _StatBadge(
                        icon: Icons.text_fields,
                        label: '$textBookmarks texts',
                        color: theme.colorScheme.secondary,
                      ),
                      const SizedBox(width: 8),
                      _StatBadge(
                        icon: Icons.screenshot,
                        label: '$screenshotBookmarks screenshots',
                        color: theme.colorScheme.tertiary,
                      ),
                    ],
                  ),
                ),
              ),
              BookmarkCard(
                bookmark: bookmark,
                onDelete: () => _deleteBookmark(bookmark),
              ),
            ],
          );
        }
        return BookmarkCard(
          bookmark: bookmark,
          onDelete: () => _deleteBookmark(bookmark),
        );
      },
    );
  }

  void _deleteAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete All'),
        content: const Text('Delete all bookmarks in this collection?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('Delete All'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      for (final b in _bookmarks.toList()) {
        widget.onBookmarkDeleted(b);
      }
      setState(() => _bookmarks.clear());
    }
  }
}

class _StatBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _StatBadge({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(label, style: theme.textTheme.bodyMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          )),
        ],
      ),
    );
  }
}
