import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/note_model.dart';
import 'auth_service.dart';

class NoteService {
  static final ValueNotifier<int> notesChanged = ValueNotifier<int>(0);
  static final ValueNotifier<int> categoriesChanged = ValueNotifier<int>(0);

  static void _notifyNotesChanged() {
    notesChanged.value++;
  }

  static const List<String> defaultCategories = [
    'Study',
    'Work',
    'Important',
    'Personal',
  ];

  static Future<String> _userId() async {
    final user = await AuthService.currentUser();
    final id = user?['id']?.toString() ?? '';

    if (id.isEmpty) {
      throw StateError('No logged-in user.');
    }

    return id;
  }

  static dynamic _decode(dynamic response) {
    if (response == null) return null;

    if (response is String) {
      final text = response.trim();
      if (text.isEmpty) return null;

      try {
        return jsonDecode(text);
      } catch (_) {
        return null;
      }
    }

    return response;
  }

  static Map<String, dynamic> _map(dynamic response) {
    final data = _decode(response);

    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);

    throw Exception('Invalid response received from server.');
  }

  static void _success(
      dynamic response, [
        String message = 'Request failed.',
      ]) {
    final data = _map(response);

    if (data['success'] != true) {
      throw Exception(data['message']?.toString() ?? message);
    }
  }

  // ============================================================
  // GET NOTES
  // ============================================================

  static Future<List<Note>> getNotes() async {
    final userId = await _userId();

    final data = _map(
      await AuthService.request({
        'action': 'get_notes',
        'userId': userId,
      }),
    );

    if (data['success'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Could not load notes.',
      );
    }

    final raw = data['notes'];
    if (raw is! List) return [];

    final notes = raw
        .whereType<Map>()
        .map((item) {
      final map = Map<String, dynamic>.from(item);
      return Note.fromMap(_normalizeServerNote(map));
    })
        .where((note) => note.userId == userId)
        .toList();

    notes.sort(
          (a, b) => b.updatedDate.compareTo(a.updatedDate),
    );

    return notes;
  }

  static Future<List<Note>> getNotesForCurrentUser() {
    return getNotes();
  }

  // ============================================================
  // CREATE NOTE
  // ============================================================

  static Future<void> createNote({
    required String title,
    required String content,
    required String category,
    required Color color,
    List<String> checklist = const [],
    List<bool> checklistChecked = const [],
    String? attachmentPath,
    String? attachmentName,
    DateTime? reminderDateTime,
    String? drawingPath,
  }) async {
    final userId = await _userId();
    final now = DateTime.now().toIso8601String();

    final response = await AuthService.request({
      'action': 'create_note',
      'userId': userId,
      'title': title.trim(),
      'content': content,
      'category': category,
      'date': now,
      'accentColor': color.value,
      'isPinned': false,
      'isFavorite': false,
      'isArchived': false,
      'checklist': checklist,
      'checklistChecked': _normalizedChecked(
        checklist,
        checklistChecked,
      ),
      'attachmentPath': attachmentPath ?? '',
      'attachmentName': attachmentName ?? '',
      'reminderDateTime': reminderDateTime?.toIso8601String() ?? '',
      'drawingPath': drawingPath ?? '',
    });

    _success(response, 'Could not create note.');
    _notifyNotesChanged();
  }

  // ============================================================
  // UPDATE NOTE
  // ============================================================

  static Future<void> updateNote(Note note) async {
    final userId = await _userId();

    final response = await AuthService.request({
      'action': 'update_note',
      'noteId': note.id,
      'userId': userId,
      'title': note.title.trim(),
      'content': note.content,
      'category': note.category,
      'date': note.date.toIso8601String(),
      'accentColor': note.accentColor.value,
      'isPinned': note.isPinned,
      'isFavorite': note.isFavorite,
      'isArchived': note.isArchived,
      'checklist': note.checklist,
      'checklistChecked': _normalizedChecked(
        note.checklist,
        note.checklistChecked,
      ),
      'attachmentPath': note.attachmentPath ?? '',
      'attachmentName': note.attachmentName ?? '',
      'reminderDateTime': note.reminderDateTime?.toIso8601String() ?? '',
      'drawingPath': note.drawingPath ?? '',
    });

    _success(response, 'Could not update note.');
    _notifyNotesChanged();
  }

  // ============================================================
  // DELETE AND RESTORE
  // ============================================================

  static Future<void> deleteNote(Note note) async {
    final userId = await _userId();

    final response = await AuthService.request({
      'action': 'delete_note',
      'noteId': note.id,
      'userId': userId,
    });

    _success(response, 'Could not move note to trash.');
    _notifyNotesChanged();
  }

  static Future<void> moveToTrash(Note note) async {
    await deleteNote(note);
  }

  static Future<void> restoreFromTrash(Note note) async {
    await restoreNote(note);
  }

  static Future<void> restoreDeletedNote(Note note) async {
    await restoreFromTrash(note);
  }

  static Future<void> restoreNote(Note note) async {
    final userId = await _userId();

    final response = await AuthService.request({
      'action': 'restore_note',
      'noteId': note.id,
      'userId': userId,
    });

    _success(response, 'Could not restore note.');
    _notifyNotesChanged();
  }

  // ============================================================
  // ARCHIVE
  // ============================================================

  static Future<void> archiveNote(Note note) async {
    final userId = await _userId();

    final response = await AuthService.request({
      'action': 'archive_note',
      'noteId': note.id,
      'userId': userId,
    });

    _success(response, 'Could not archive note.');
    _notifyNotesChanged();
  }

  static Future<void> unarchiveNote(Note note) async {
    final userId = await _userId();

    final response = await AuthService.request({
      'action': 'unarchive_note',
      'noteId': note.id,
      'userId': userId,
    });

    _success(response, 'Could not unarchive note.');
    _notifyNotesChanged();
  }

  // ============================================================
  // PERMANENT DELETE
  // ============================================================

  static Future<void> permanentlyDelete(Note note) async {
    final userId = await _userId();

    final response = await AuthService.request({
      'action': 'permanent_delete_note',
      'noteId': note.id,
      'userId': userId,
    });

    _success(response, 'Could not permanently delete note.');
    _notifyNotesChanged();
  }

  static Future<void> deletePermanently(Note note) async {
    await permanentlyDelete(note);
  }

  // ============================================================
  // PIN AND FAVORITE
  // ============================================================

  static Future<void> togglePinned(Note note) async {
    await updateNote(
      note.copyWith(isPinned: !note.isPinned),
    );
  }

  static Future<void> toggleFavorite(Note note) async {
    await updateNote(
      note.copyWith(isFavorite: !note.isFavorite),
    );
  }

  // ============================================================
  // GET CATEGORIES
  // ============================================================

  static Future<List<String>> getCategories() async {
    final userId = await _userId();

    final data = _map(
      await AuthService.request({
        'action': 'get_categories',
        'userId': userId,
      }),
    );

    if (data['success'] != true) {
      throw Exception(
        data['message']?.toString() ?? 'Could not load categories.',
      );
    }

    final raw = data['categories'];

    if (raw is! List) {
      return List<String>.from(defaultCategories);
    }

    final names = raw
        .whereType<Map>()
        .map((item) => item['name']?.toString() ?? '')
        .where((name) => name.trim().isNotEmpty)
        .toList();

    if (names.isEmpty) {
      return List<String>.from(defaultCategories);
    }

    return names;
  }

  // ============================================================
  // ADD CATEGORY
  // ============================================================

  static Future<void> addCategory(String category) async {
    final clean = category.trim();
    if (clean.isEmpty) return;

    final userId = await _userId();

    final response = await AuthService.request({
      'action': 'create_category',
      'userId': userId,
      'name': clean,
    });

    _success(response, 'Could not create category.');

    categoriesChanged.value++;
  }

  // ============================================================
  // DELETE CATEGORY
  // ============================================================

  static Future<void> deleteCategory(String category) async {
    final isDefault = defaultCategories.any(
          (item) => item.toLowerCase() == category.toLowerCase(),
    );

    if (isDefault) return;

    final userId = await _userId();
    final categories = await _getCategoryObjects(userId);

    final match = categories.firstWhere(
          (item) =>
      (item['name']?.toString() ?? '').toLowerCase() ==
          category.toLowerCase(),
      orElse: () => <String, dynamic>{},
    );

    final id = match['id']?.toString() ?? '';
    if (id.isEmpty) return;

    final response = await AuthService.request({
      'action': 'delete_category',
      'userId': userId,
      'categoryId': id,
    });

    _success(response, 'Could not delete category.');

    categoriesChanged.value++;
  }

  static Future<List<Map<String, dynamic>>> _getCategoryObjects(
      String userId,
      ) async {
    final data = _map(
      await AuthService.request({
        'action': 'get_categories',
        'userId': userId,
      }),
    );

    final raw = data['categories'];
    if (raw is! List) return [];

    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // ============================================================
  // CHECKLIST NORMALIZATION
  // ============================================================

  static List<bool> _normalizedChecked(
      List<String> items,
      List<bool> checked,
      ) {
    return List<bool>.generate(
      items.length,
          (index) => index < checked.length ? checked[index] : false,
    );
  }

  // ============================================================
  // NORMALIZE SERVER NOTE
  // ============================================================

  static Map<String, dynamic> _normalizeServerNote(
      Map<String, dynamic> map,
      ) {
    List<dynamic> jsonList(dynamic value) {
      dynamic current = value;

      // Some older deployments may have stored JSON as a JSON-encoded string
      // twice. Decode up to two levels so checklist data remains readable.
      for (var attempt = 0; attempt < 2; attempt++) {
        if (current is List) return current;
        if (current is! String || current.trim().isEmpty) break;
        try {
          current = jsonDecode(current);
        } catch (_) {
          break;
        }
      }

      return current is List ? current : <dynamic>[];
    }

    final checklistRaw = jsonList(map['checklist']);
    final checkedRaw = jsonList(map['checklistChecked']);

    return {
      ...map,
      'title': map['title'] ?? '',
      'content': map['content'] ?? '',
      'category': map['category'] ?? 'Personal',
      'date': map['date'] ?? DateTime.now().toIso8601String(),
      'updatedDate': map['updatedDate'] ??
          map['date'] ??
          DateTime.now().toIso8601String(),
      'accentColor': _colorInt(map['accentColor']),
      'isPinned': _toBool(map['isPinned']),
      'isFavorite': _toBool(map['isFavorite']),
      'isArchived': _toBool(map['isArchived']),
      'isDeleted': _toBool(map['isDeleted']),
      'checklist': checklistRaw.map((item) => item.toString()).toList(),
      'checklistChecked': checkedRaw.map(_toBool).toList(),
      'attachmentPath': _emptyToNull(map['attachmentPath']),
      'attachmentName': _emptyToNull(map['attachmentName']),
      'reminderDateTime': _emptyToNull(map['reminderDateTime']),
      'drawingPath': _emptyToNull(map['drawingPath']),
    };
  }

  static int _colorInt(dynamic value) {
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0xFF3B82F6;
  }

  static String? _emptyToNull(dynamic value) {
    final text = value?.toString() ?? '';
    return text.isEmpty ? null : text;
  }

  static bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;

    final text = value?.toString().toLowerCase() ?? '';
    return text == 'true' || text == '1';
  }
}