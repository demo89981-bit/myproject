import 'package:flutter/material.dart';

class Note {
  final String id;
  final String userId;

  String title;
  String content;
  String category;

  DateTime date;
  DateTime updatedDate;

  Color accentColor;

  bool isPinned;
  bool isFavorite;
  bool isArchived;
  bool isDeleted;

  List<String> checklist;
  List<bool> checklistChecked;

  String? attachmentPath;
  DateTime? reminderDateTime;

  String? audioDuration;
  String? attachmentName;
  String? drawingPath;

  Note({
    required this.id,
    required this.userId,
    required this.title,
    required this.content,
    required this.category,
    required this.date,
    DateTime? updatedDate,
    this.accentColor = const Color(0xFF3B82F6),
    this.isPinned = false,
    this.isFavorite = false,
    this.isArchived = false,
    this.isDeleted = false,
    this.checklist = const [],
    this.checklistChecked = const [],
    this.attachmentPath,
    this.reminderDateTime,
    this.audioDuration,
    this.attachmentName,
    this.drawingPath,
  }) : updatedDate = updatedDate ?? date;

  Note copyWith({
    String? id,
    String? userId,
    String? title,
    String? content,
    String? category,
    DateTime? date,
    DateTime? updatedDate,
    Color? accentColor,
    bool? isPinned,
    bool? isFavorite,
    bool? isArchived,
    bool? isDeleted,
    List<String>? checklist,
    List<bool>? checklistChecked,
    String? attachmentPath,
    DateTime? reminderDateTime,
    String? audioDuration,
    String? attachmentName,
    String? drawingPath,
    bool clearAttachment = false,
    bool clearReminder = false,
    bool clearDrawing = false,
  }) {
    return Note(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      date: date ?? this.date,
      updatedDate: updatedDate ?? this.updatedDate,
      accentColor: accentColor ?? this.accentColor,
      isPinned: isPinned ?? this.isPinned,
      isFavorite: isFavorite ?? this.isFavorite,
      isArchived: isArchived ?? this.isArchived,
      isDeleted: isDeleted ?? this.isDeleted,
      checklist: checklist ??
          List<String>.from(this.checklist),
      checklistChecked: checklistChecked ??
          List<bool>.from(this.checklistChecked),

      attachmentPath: clearAttachment
          ? null
          : attachmentPath ?? this.attachmentPath,

      reminderDateTime: clearReminder
          ? null
          : reminderDateTime ?? this.reminderDateTime,

      audioDuration:
      audioDuration ?? this.audioDuration,

      attachmentName:
      clearAttachment
          ? null
          : attachmentName ?? this.attachmentName,

      drawingPath: clearDrawing ? null : (drawingPath ?? this.drawingPath),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'content': content,
      'category': category,
      'date': date.toIso8601String(),
      'updatedDate': updatedDate.toIso8601String(),
      'accentColor': accentColor.value,
      'isPinned': isPinned,
      'isFavorite': isFavorite,
      'isArchived': isArchived,
      'isDeleted': isDeleted,
      'checklist': checklist,
      'checklistChecked': checklistChecked,
      'attachmentPath': attachmentPath,
      'reminderDateTime':
      reminderDateTime?.toIso8601String(),
      'audioDuration': audioDuration,
      'attachmentName': attachmentName,
      'drawingPath': drawingPath,
    };
  }

  factory Note.fromMap(
      Map<String, dynamic> map,
      ) {
    final checklist = List<String>.from(
      map['checklist'] ?? <String>[],
    );

    final checked = List<bool>.from(
      map['checklistChecked'] ?? <bool>[],
    );

    final normalizedChecked =
    List<bool>.generate(
      checklist.length,
          (index) {
        if (index < checked.length) {
          return checked[index];
        }

        return false;
      },
    );

    return Note(
      id: map['id']?.toString() ?? '',
      userId: map['userId']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      content: map['content']?.toString() ?? '',
      category:
      map['category']?.toString() ?? 'Study',

      date: DateTime.tryParse(
        map['date']?.toString() ?? '',
      ) ??
          DateTime.now(),

      updatedDate: DateTime.tryParse(
        map['updatedDate']?.toString() ?? '',
      ) ??
          DateTime.tryParse(
            map['date']?.toString() ?? '',
          ) ??
          DateTime.now(),

      accentColor: Color(
        (map['accentColor'] as num?)?.toInt() ??
            0xFF3B82F6,
      ),

      isPinned:
      map['isPinned'] as bool? ?? false,

      isFavorite:
      map['isFavorite'] as bool? ?? false,

      isArchived:
      map['isArchived'] as bool? ?? false,

      isDeleted:
      map['isDeleted'] as bool? ?? false,

      checklist: checklist,

      checklistChecked:
      normalizedChecked,

      attachmentPath:
      map['attachmentPath']?.toString(),

      reminderDateTime:
      map['reminderDateTime'] != null
          ? DateTime.tryParse(
        map['reminderDateTime']
            .toString(),
      )
          : null,

      audioDuration:
      map['audioDuration']?.toString(),

      attachmentName:
      map['attachmentName']?.toString(),

      drawingPath:
      map['drawingPath']?.toString(),
    );
  }
}