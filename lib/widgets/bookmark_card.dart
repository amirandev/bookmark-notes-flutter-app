import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/bookmark.dart';

class BookmarkCard extends StatelessWidget {
  final Bookmark bookmark;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const BookmarkCard({
    super.key,
    required this.bookmark,
    this.onTap,
    this.onDelete,
  });

  Future<void> _openUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return switch (bookmark.type) {
      BookmarkType.link => _buildLinkCard(context, theme),
      BookmarkType.text => _buildTextCard(context, theme),
      BookmarkType.screenshot => _buildScreenshotCard(context, theme),
    };
  }

  Widget _buildLinkCard(BuildContext context, ThemeData theme) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (bookmark.imageUrl != null && bookmark.imageUrl!.isNotEmpty)
            GestureDetector(
              onTap: () => bookmark.url != null ? _openUrl(bookmark.url!) : null,
              child: Container(
                height: 180,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                ),
                child: Image.network(
                  bookmark.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 180,
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return Container(
                      height: 180,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    );
                  },
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(14, bookmark.imageUrl != null ? 12 : 14, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => bookmark.url != null ? _openUrl(bookmark.url!) : null,
                  child: Row(
                    children: [
                      if (bookmark.faviconUrl != null && bookmark.faviconUrl!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Image.network(
                            bookmark.faviconUrl!,
                            width: 18,
                            height: 18,
                            errorBuilder: (_, _, _) => Icon(
                              Icons.public,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          bookmark.title.isNotEmpty ? bookmark.title : (bookmark.url ?? ''),
                          style: theme.textTheme.titleMedium,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                if (bookmark.url != null && bookmark.url!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () => _openUrl(bookmark.url!),
                    child: Text(
                      bookmark.url!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                if (bookmark.notes != null && bookmark.notes!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    bookmark.notes!,
                    style: theme.textTheme.bodyLarge,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _buildTextCard(BuildContext context, ThemeData theme) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                bookmark.notes != null && bookmark.notes!.length > 100
                    ? Icons.notes_rounded
                    : Icons.text_fields,
                color: theme.colorScheme.primary,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bookmark.title.isNotEmpty ? bookmark.title : 'Note',
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (bookmark.notes != null && bookmark.notes!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      bookmark.notes!,
                      style: theme.textTheme.bodyLarge,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    _formatDate(bookmark.createdAt),
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            if (onDelete != null)
              IconButton(
                icon: Icon(Icons.delete_outline, size: 20, color: theme.colorScheme.error),
                onPressed: onDelete,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
          ],
        ),
      ),
    ),
    );
  }

  Widget _buildScreenshotCard(BuildContext context, ThemeData theme) {
    final hasLocalImage = bookmark.localImagePath != null &&
        bookmark.localImagePath!.isNotEmpty &&
        File(bookmark.localImagePath!).existsSync();
    final hasNetworkImage = bookmark.imageUrl != null && bookmark.imageUrl!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasLocalImage || hasNetworkImage)
            Container(
              height: 200,
              width: double.infinity,
              color: theme.colorScheme.surfaceContainerHighest,
              child: hasLocalImage
                  ? Image.file(
                      File(bookmark.localImagePath!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imagePlaceholder(theme),
                    )
                  : Image.network(
                      bookmark.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imagePlaceholder(theme),
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;
                        return Container(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                        );
                      },
                    ),
            )
          else
            _imagePlaceholder(theme),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (bookmark.title.isNotEmpty) ...[
                  Text(
                    bookmark.title,
                    style: theme.textTheme.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                ],
                if (bookmark.notes != null && bookmark.notes!.isNotEmpty) ...[
                  Text(
                    bookmark.notes!,
                    style: theme.textTheme.bodyLarge,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  _formatDate(bookmark.createdAt),
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    );
  }

  Widget _imagePlaceholder(ThemeData theme) {
    return Container(
      height: 200,
      color: theme.colorScheme.surfaceContainerHighest,
      child: Icon(Icons.image_outlined, size: 48, color: theme.colorScheme.onSurfaceVariant),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.month}/${date.day}/${date.year}';
  }
}
