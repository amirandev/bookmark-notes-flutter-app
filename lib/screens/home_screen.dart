import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/collection.dart';
import '../models/bookmark.dart';
import '../models/reminder.dart';
import '../services/storage_service.dart';
import '../services/notification_service.dart';
import '../widgets/collection_card.dart';
import '../widgets/bookmark_card.dart';
import '../widgets/reminder_card.dart';
import '../widgets/create_collection_dialog.dart';
import '../widgets/add_bookmark_sheet.dart';
import '../widgets/add_reminder_sheet.dart';
import 'collection_detail_screen.dart';

const int _pageSize = 20;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _storage = StorageService();
  List<Collection> _collections = [];
  List<Bookmark> _bookmarks = [];
  List<Reminder> _reminders = [];
  bool _loading = true;
  int _currentTab = 0;

  bool _noteSortAsc = true;
  DateTime? _noteMonthFilter;
  DateTimeRange? _noteDateRange;

  bool _linkSortAsc = true;
  DateTime? _linkMonthFilter;
  DateTimeRange? _linkDateRange;

  int _notePage = 1;
  int _linkPage = 1;
  final _noteScrollController = ScrollController();
  final _linkScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadData();
    _noteScrollController.addListener(_onNoteScroll);
    _linkScrollController.addListener(_onLinkScroll);
  }

  @override
  void dispose() {
    _noteScrollController.dispose();
    _linkScrollController.dispose();
    super.dispose();
  }

  void _onNoteScroll() {
    if (_noteScrollController.position.pixels >= _noteScrollController.position.maxScrollExtent - 200) {
      setState(() => _notePage++);
    }
  }

  void _onLinkScroll() {
    if (_linkScrollController.position.pixels >= _linkScrollController.position.maxScrollExtent - 200) {
      setState(() => _linkPage++);
    }
  }

  Future<void> _loadData() async {
    final collections = await _storage.loadCollections();
    final bookmarks = await _storage.loadBookmarks();
    final reminders = await _storage.loadReminders();
    if (mounted) {
      setState(() {
        _collections = collections;
        _bookmarks = bookmarks;
        _reminders = reminders;
        _loading = false;
      });
    }
  }

  List<Bookmark> get _notes =>
      _bookmarks.where((b) => b.type == BookmarkType.text).toList();

  List<Bookmark> get _links =>
      _bookmarks.where((b) => b.type == BookmarkType.link).toList();

  List<DateTime> _monthsFrom(List<Bookmark> items) {
    final months = <DateTime>{};
    for (final b in items) {
      final m = DateTime(b.createdAt.year, b.createdAt.month);
      months.add(m);
    }
    final sorted = months.toList()..sort((a, b) => b.compareTo(a));
    return sorted;
  }

  List<Bookmark> _filterAndSort(List<Bookmark> items, bool sortAsc, DateTime? monthFilter, DateTimeRange? dateRange) {
    var result = items;

    if (monthFilter != null) {
      result = result.where((b) =>
        b.createdAt.year == monthFilter.year &&
        b.createdAt.month == monthFilter.month
      ).toList();
    }

    if (dateRange != null) {
      result = result.where((b) =>
        !b.createdAt.isBefore(dateRange.start) &&
        !b.createdAt.isAfter(dateRange.end)
      ).toList();
    }

    result.sort((a, b) => sortAsc
        ? a.createdAt.compareTo(b.createdAt)
        : b.createdAt.compareTo(a.createdAt));
    return result;
  }

  Future<void> _addCollection() async {
    showDialog(
      context: context,
      builder: (_) => CreateCollectionDialog(
        onCreated: (collection) async {
          _collections.add(collection);
          await _storage.saveCollections(_collections);
          setState(() {});
        },
      ),
    );
  }

  Future<void> _addBookmark() async {
    if (_collections.isEmpty) return;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddBookmarkSheet(
        collections: _collections,
        onAdded: (bookmark) async {
          _bookmarks.add(bookmark);
          await _storage.saveBookmarks(_bookmarks);
          setState(() {});
        },
      ),
    );
  }

  void _addReminder() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddReminderSheet(
        onSaved: (reminder) async {
          await _storage.saveReminder(reminder);
          if (reminder.isActive) {
            await NotificationService.scheduleReminder(
              id: reminder.id.hashCode,
              title: reminder.title,
              body: reminder.notes,
              scheduledAt: reminder.scheduledAt,
              repeatType: reminder.repeatType,
              repeatDays: reminder.repeatDays,
            );
          }
          _reminders.add(reminder);
          setState(() {});
        },
      ),
    );
  }

  void _editReminder(Reminder reminder) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddReminderSheet(
        existing: reminder,
        onSaved: (updated) async {
          await _storage.updateReminder(updated);
          await NotificationService.cancelReminder(reminder.id.hashCode);
          if (updated.isActive) {
            await NotificationService.scheduleReminder(
              id: updated.id.hashCode,
              title: updated.title,
              body: updated.notes,
              scheduledAt: updated.scheduledAt,
              repeatType: updated.repeatType,
              repeatDays: updated.repeatDays,
            );
          }
          final idx = _reminders.indexWhere((r) => r.id == updated.id);
          if (idx != -1) _reminders[idx] = updated;
          setState(() {});
        },
      ),
    );
  }

  Future<void> _testNotification() async {
    final error = await NotificationService.showTestNotification();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error ?? 'Notification sent! Check your notification shade.'),
          backgroundColor: error != null ? Colors.red : Colors.green,
        ),
      );
    }
  }

  Future<void> _toggleReminder(Reminder reminder) async {
    if (reminder.isCompleted) return;
    final updated = reminder.copyWith(isCompleted: true);
    await _storage.updateReminder(updated);
    await NotificationService.cancelReminder(reminder.id.hashCode);
    final idx = _reminders.indexWhere((r) => r.id == updated.id);
    if (idx != -1) _reminders[idx] = updated;
    setState(() {});
  }

  Future<void> _deleteReminder(Reminder reminder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Reminder'),
        content: Text('Delete "${reminder.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await _storage.deleteReminder(reminder.id);
      await NotificationService.cancelReminder(reminder.id.hashCode);
      setState(() => _reminders.removeWhere((r) => r.id == reminder.id));
    }
  }

  Future<void> _deleteCollection(Collection collection) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Collection'),
        content: Text('Delete "${collection.name}" and all its bookmarks?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _collections.removeWhere((c) => c.id == collection.id);
        _bookmarks.removeWhere((b) => b.collectionId == collection.id);
      });
      await _storage.saveCollections(_collections);
      await _storage.saveBookmarks(_bookmarks);
    }
  }

  Future<void> _deleteBookmark(Bookmark bookmark) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete'),
        content: Text('Delete "${bookmark.title.isNotEmpty ? bookmark.title : 'this bookmark'}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _bookmarks.removeWhere((b) => b.id == bookmark.id));
      await _storage.saveBookmarks(_bookmarks);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _copyLink(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link copied'), duration: Duration(seconds: 1)),
      );
    }
  }

  void _viewImageFullScreen(String path, {bool isNetwork = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            iconTheme: const IconThemeData(color: Colors.white),
            elevation: 0,
          ),
          body: Center(
            child: InteractiveViewer(
              maxScale: 5,
              child: isNetwork
                  ? Image.network(path, fit: BoxFit.contain, errorBuilder: (_, _, _) => const Icon(Icons.broken_image, color: Colors.white, size: 64))
                  : Image.file(File(path), fit: BoxFit.contain, errorBuilder: (_, _, _) => const Icon(Icons.broken_image, color: Colors.white, size: 64)),
            ),
          ),
        ),
      ),
    );
  }

  void _showBookmarkActions(Bookmark bookmark) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (bookmark.title.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
                  child: Text(
                    bookmark.title,
                    style: Theme.of(ctx).textTheme.titleLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              if (bookmark.url != null && bookmark.url!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: Text(
                    bookmark.url!,
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(ctx).colorScheme.primary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ),
              if (bookmark.notes != null && bookmark.notes!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                  child: Text(
                    bookmark.notes!,
                    style: Theme.of(ctx).textTheme.bodyLarge,
                    maxLines: 5,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const Divider(),
              if (bookmark.type == BookmarkType.link && bookmark.url != null) ...[
                ListTile(
                  leading: const Icon(Icons.open_in_browser),
                  title: const Text('Open in browser'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _openUrl(bookmark.url!);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.copy),
                  title: const Text('Copy link'),
                  onTap: () {
                    Navigator.pop(ctx);
                    _copyLink(bookmark.url!);
                  },
                ),
              ],
              if (bookmark.type == BookmarkType.screenshot) ...[
                if (bookmark.localImagePath != null)
                  ListTile(
                    leading: const Icon(Icons.image),
                    title: const Text('View full screen'),
                    onTap: () {
                      Navigator.pop(ctx);
                      _viewImageFullScreen(bookmark.localImagePath!);
                    },
                  ),
                if (bookmark.imageUrl != null && bookmark.localImagePath == null)
                  ListTile(
                    leading: const Icon(Icons.image),
                    title: const Text('View full screen'),
                    onTap: () {
                      Navigator.pop(ctx);
                      _viewImageFullScreen(bookmark.imageUrl!, isNetwork: true);
                    },
                  ),
              ],
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.pop(ctx);
                  _editBookmark(bookmark);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
                title: Text('Delete', style: TextStyle(color: Theme.of(ctx).colorScheme.error)),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteBookmark(bookmark);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editBookmark(Bookmark bookmark) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddBookmarkSheet(
        collections: _collections,
        existing: bookmark,
        onAdded: (updated) async {
          final idx = _bookmarks.indexWhere((b) => b.id == updated.id);
          if (idx != -1) {
            _bookmarks[idx] = updated;
            await _storage.updateBookmark(updated);
            setState(() {});
          }
        },
      ),
    );
  }

  Future<void> _openCollection(Collection collection) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CollectionDetailScreen(
          collection: collection,
          collections: _collections,
          bookmarks: _bookmarks.where((b) => b.collectionId == collection.id).toList(),
          onBookmarkAdded: (bookmark) async {
            _bookmarks.add(bookmark);
            await _storage.saveBookmarks(_bookmarks);
            setState(() {});
          },
          onBookmarkDeleted: (bookmark) async {
            _bookmarks.removeWhere((b) => b.id == bookmark.id);
            await _storage.saveBookmarks(_bookmarks);
            setState(() {});
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(['Collections', 'Notes', 'Links', 'Reminders'][_currentTab]),
        actions: [
          if (_currentTab == 1 || _currentTab == 2)
            IconButton(
              icon: const Icon(Icons.search),
              onPressed: () => _showSearch(context, _currentTab),
            ),
          if (_currentTab == 0)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'add_collection') _addCollection();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'add_collection', child: Text('New Collection')),
              ],
            ),
          if (_currentTab == 3)
            IconButton(
              icon: const Icon(Icons.bug_report_outlined),
              tooltip: 'Test notification',
              onPressed: () => _testNotification(),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : IndexedStack(
              index: _currentTab,
              children: [
                _buildCollectionsTab(),
                _buildNotesTab(),
                _buildLinksTab(),
                _buildRemindersTab(),
              ],
            ),
      floatingActionButton: _currentTab == 3
          ? FloatingActionButton(
              onPressed: _addReminder,
              child: const Icon(Icons.add_alarm),
            )
          : _currentTab == 0
              ? FloatingActionButton(
                  onPressed: _addCollection,
                  child: const Icon(Icons.add),
                )
              : FloatingActionButton(
                  onPressed: _addBookmark,
                  child: const Icon(Icons.add),
                ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentTab,
        onDestinationSelected: (i) => setState(() => _currentTab = i),
        backgroundColor: Colors.white,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.folder_outlined), label: 'Collections'),
          NavigationDestination(icon: Icon(Icons.notes_rounded), label: 'Notes'),
          NavigationDestination(icon: Icon(Icons.link), label: 'Links'),
          NavigationDestination(icon: Icon(Icons.notifications_outlined), label: 'Reminders'),
        ],
      ),
    );
  }

  void _showSearch(BuildContext context, int tab) {
    showSearch(
      context: context,
      delegate: _BookmarkSearchDelegate(
        bookmarks: tab == 1 ? _notes : _links,
        onDelete: _deleteBookmark,
        onTap: _showBookmarkActions,
      ),
    );
  }

  Widget _buildCollectionsTab() {
    if (_collections.isEmpty) return _buildEmptyState();
    return _buildCollectionsContent();
  }

  Widget _buildNotesTab() {
    final notes = _notes;
    final filtered = _filterAndSort(notes, _noteSortAsc, _noteMonthFilter, _noteDateRange);
    final paginated = filtered.take(_notePage * _pageSize).toList();
    return _buildFilterableList(
      items: paginated,
      allItems: notes,
      sortAsc: _noteSortAsc,
      hasMore: paginated.length < filtered.length,
      emptyIcon: Icons.notes_rounded,
      emptyTitle: 'No notes yet',
      emptySub: 'Tap + to add a note',
      scrollController: _noteScrollController,
      onToggleSort: () => setState(() {
        _noteSortAsc = !_noteSortAsc;
        _notePage = 1;
      }),
      onMonthFilter: (m) => setState(() {
        _noteMonthFilter = m;
        _notePage = 1;
        if (m != null) _noteDateRange = null;
      }),
      onDateRange: (r) => setState(() {
        _noteDateRange = r;
        _notePage = 1;
        if (r != null) _noteMonthFilter = null;
      }),
      onClear: () => setState(() {
        _noteMonthFilter = null;
        _noteDateRange = null;
        _noteSortAsc = true;
        _notePage = 1;
      }),
    );
  }

  Widget _buildLinksTab() {
    final links = _links;
    final filtered = _filterAndSort(links, _linkSortAsc, _linkMonthFilter, _linkDateRange);
    final paginated = filtered.take(_linkPage * _pageSize).toList();
    return _buildFilterableList(
      items: paginated,
      allItems: links,
      sortAsc: _linkSortAsc,
      hasMore: paginated.length < filtered.length,
      emptyIcon: Icons.link,
      emptyTitle: 'No links yet',
      emptySub: 'Tap + to add a link',
      scrollController: _linkScrollController,
      onToggleSort: () => setState(() {
        _linkSortAsc = !_linkSortAsc;
        _linkPage = 1;
      }),
      onMonthFilter: (m) => setState(() {
        _linkMonthFilter = m;
        _linkPage = 1;
        if (m != null) _linkDateRange = null;
      }),
      onDateRange: (r) => setState(() {
        _linkDateRange = r;
        _linkPage = 1;
        if (r != null) _linkMonthFilter = null;
      }),
      onClear: () => setState(() {
        _linkMonthFilter = null;
        _linkDateRange = null;
        _linkSortAsc = true;
        _linkPage = 1;
      }),
    );
  }

  Widget _buildRemindersTab() {
    if (_reminders.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notifications_none, size: 64,
                  color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
              const SizedBox(height: 16),
              Text('No reminders yet', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text('Tap + to set a reminder', style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      );
    }

    final sorted = List<Reminder>.from(_reminders)
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return b.scheduledAt.compareTo(a.scheduledAt);
      });

    return ListView.builder(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      itemCount: sorted.length,
      itemBuilder: (_, i) {
        final r = sorted[i];
        return ReminderCard(
          reminder: r,
          onTap: () => _editReminder(r),
          onDelete: () => _deleteReminder(r),
          onToggle: () => _toggleReminder(r),
        );
      },
    );
  }

  Widget _buildFilterableList({
    required List<Bookmark> items,
    required List<Bookmark> allItems,
    required bool sortAsc,
    required bool hasMore,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptySub,
    required ScrollController scrollController,
    required VoidCallback onToggleSort,
    required ValueChanged<DateTime?> onMonthFilter,
    required ValueChanged<DateTimeRange?> onDateRange,
    required VoidCallback onClear,
  }) {
    final months = _monthsFrom(allItems);
    final hasFilter = _noteMonthFilter != null || _noteDateRange != null;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (months.isNotEmpty)
                    Expanded(
                      child: SizedBox(
                        height: 36,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: months.length + 1,
                          separatorBuilder: (_, _) => const SizedBox(width: 6),
                          itemBuilder: (_, i) {
                            final isAll = i == 0;
                            final selected = isAll
                                ? _noteMonthFilter == null && _noteDateRange == null
                                : _noteMonthFilter == months[i - 1];
                            final label = isAll
                                ? 'All'
                                : _monthLabel(months[i - 1]);
                            return FilterChip(
                              label: Text(label, style: const TextStyle(fontSize: 12)),
                              selected: selected,
                              onSelected: (_) {
                                if (isAll) {
                                  onClear();
                                } else {
                                  onMonthFilter(months[i - 1]);
                                }
                              },
                              visualDensity: VisualDensity.compact,
                              checkmarkColor: Theme.of(context).colorScheme.onPrimary,
                            );
                          },
                        ),
                      ),
                    ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: Icon(sortAsc ? Icons.arrow_upward : Icons.arrow_downward, size: 20),
                    onPressed: onToggleSort,
                    tooltip: sortAsc ? 'Oldest first' : 'Newest first',
                  ),
                  IconButton(
                    icon: const Icon(Icons.date_range, size: 20),
                    onPressed: () async {
                      final range = await showDateRangePicker(
                        context: context,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (range != null) onDateRange(range);
                    },
                    tooltip: 'Date range',
                  ),
                  if (hasFilter)
                    IconButton(
                      icon: const Icon(Icons.clear_all, size: 20),
                      onPressed: onClear,
                      tooltip: 'Clear filters',
                    ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(emptyIcon, size: 64,
                            color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.4)),
                        const SizedBox(height: 16),
                        Text(emptyTitle, style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(emptySub, style: Theme.of(context).textTheme.bodyMedium),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: scrollController,
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: items.length + (hasMore ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (i == items.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      );
                    }
                    return BookmarkCard(
                      bookmark: items[i],
                      onTap: () => _showBookmarkActions(items[i]),
                      onDelete: () => _deleteBookmark(items[i]),
                    );
                  },
                ),
        ),
      ],
    );
  }

  String _monthLabel(DateTime m) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[m.month - 1]} ${m.year}';
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.bookmark_add, size: 40, color: theme.colorScheme.primary),
            ),
            const SizedBox(height: 20),
            Text('Save what matters', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Create collections to organize your bookmarks\nand notes in one place',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _addCollection,
              icon: const Icon(Icons.add),
              label: const Text('Create Your First Collection'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCollectionsContent() {
    final theme = Theme.of(context);
    final totalBookmarks = _bookmarks.length;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Your Collections', style: theme.textTheme.titleLarge),
                Text(
                  '$totalBookmarks saved',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 80),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.85,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final collection = _collections[index];
                return CollectionCard(
                  collection: collection,
                  bookmarks: _bookmarks
                      .where((b) => b.collectionId == collection.id)
                      .toList(),
                  onTap: () => _openCollection(collection),
                  onDelete: () => _deleteCollection(collection),
                );
              },
              childCount: _collections.length,
            ),
          ),
        ),
      ],
    );
  }
}

class _BookmarkSearchDelegate extends SearchDelegate<Bookmark?> {
  final List<Bookmark> bookmarks;
  final Function(Bookmark) onDelete;
  final Function(Bookmark) onTap;

  _BookmarkSearchDelegate({
    required this.bookmarks,
    required this.onDelete,
    required this.onTap,
  });

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(icon: const Icon(Icons.clear), onPressed: () => query = ''),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final results = bookmarks.where((b) {
      final q = query.toLowerCase();
      return b.title.toLowerCase().contains(q) ||
          (b.url?.toLowerCase().contains(q) ?? false) ||
          (b.notes?.toLowerCase().contains(q) ?? false);
    }).toList();

    if (results.isEmpty) {
      return Center(
        child: Text(query.isEmpty ? 'Start typing to search' : 'No results found'),
      );
    }

    return ListView.builder(
      itemCount: results.length,
      itemBuilder: (_, i) => BookmarkCard(
        bookmark: results[i],
        onTap: () {
          onTap(results[i]);
          close(context, null);
        },
        onDelete: () {
          onDelete(results[i]);
          close(context, null);
        },
      ),
    );
  }
}
