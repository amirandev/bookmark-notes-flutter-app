import 'package:flutter/material.dart';

class IconUtils {
  static const Map<String, IconData> iconMap = {
    'bookmark': Icons.bookmark,
    'folder': Icons.folder,
    'link': Icons.link,
    'article': Icons.article,
    'star': Icons.star,
    'favorite': Icons.favorite,
    'code': Icons.code,
    'school': Icons.school,
    'work': Icons.work,
    'travel': Icons.travel_explore,
    'music': Icons.music_note,
    'video': Icons.video_library,
    'photo': Icons.photo_library,
    'shopping': Icons.shopping_bag,
    'lightbulb': Icons.lightbulb,
  };

  static final List<String> iconNames = iconMap.keys.toList();

  static IconData resolve(String name) {
    return iconMap[name] ?? Icons.bookmark;
  }
}
