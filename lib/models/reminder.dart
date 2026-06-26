class Reminder {
  final String id;
  final String title;
  final String? notes;
  final DateTime scheduledAt;
  final bool isCompleted;
  final bool isActive;
  final String repeatType;
  final String? repeatDays;

  Reminder({
    required this.id,
    required this.title,
    this.notes,
    required this.scheduledAt,
    this.isCompleted = false,
    this.isActive = true,
    this.repeatType = 'none',
    this.repeatDays,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'scheduledAt': scheduledAt.toIso8601String(),
        'isCompleted': isCompleted ? 1 : 0,
        'isActive': isActive ? 1 : 0,
        'repeatType': repeatType,
        'repeatDays': repeatDays,
      };

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
        id: json['id'] as String,
        title: json['title'] as String,
        notes: json['notes'] as String?,
        scheduledAt: DateTime.parse(json['scheduledAt'] as String),
        isCompleted: (json['isCompleted'] as int?) == 1,
        isActive: (json['isActive'] as int?) != 0,
        repeatType: json['repeatType'] as String? ?? 'none',
        repeatDays: json['repeatDays'] as String?,
      );

  Reminder copyWith({
    String? id,
    String? title,
    String? notes,
    DateTime? scheduledAt,
    bool? isCompleted,
    bool? isActive,
    String? repeatType,
    String? repeatDays,
  }) =>
      Reminder(
        id: id ?? this.id,
        title: title ?? this.title,
        notes: notes ?? this.notes,
        scheduledAt: scheduledAt ?? this.scheduledAt,
        isCompleted: isCompleted ?? this.isCompleted,
        isActive: isActive ?? this.isActive,
        repeatType: repeatType ?? this.repeatType,
        repeatDays: repeatDays ?? this.repeatDays,
      );
}
