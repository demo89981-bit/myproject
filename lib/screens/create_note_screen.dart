import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../models/note_model.dart';
import '../services/note_service.dart';
import '../theme/app_theme.dart';
import 'paint_draw_screen.dart';

class CreateNoteScreen extends StatefulWidget {
  final bool isEditing;
  final Note? note;
  final String? initialTitle;
  final String? initialContent;

  const CreateNoteScreen({
    super.key,
    this.isEditing = false,
    this.note,
    this.initialTitle,
    this.initialContent,
  });

  @override
  State<CreateNoteScreen> createState() => _CreateNoteScreenState();
}

class _CreateNoteScreenState extends State<CreateNoteScreen> {
  late TextEditingController _titleController;
  late TextEditingController _contentController;

  List<String> _categories = [];
  String _selectedCategory = 'Study';
  bool _loadingCategories = true;
  bool _saving = false;

  final List<Color> _colors = const [
    Color(0xFF3B82F6),
    Color(0xFF8B5CF6),
    Color(0xFF64748B),
    Color(0xFF06B6D4),
    Color(0xFFEF4444),
  ];

  int _selectedColorIndex = 0;

  final List<String> _checklist = [];
  final List<bool> _checked = [];

  String? _attachmentPath;
  String? _attachmentName;
  String? _drawingData;
  DateTime? _reminderDateTime;

  @override
  void initState() {
    super.initState();

    final note = widget.note;

    _titleController = TextEditingController(
      text: note?.title ?? widget.initialTitle ?? '',
    );

    _contentController = TextEditingController(
      text: note?.content ?? widget.initialContent ?? '',
    );

    if (note != null) {
      _selectedCategory = note.category;

      final colorIndex = _colors.indexWhere(
            (color) => color.value == note.accentColor.value,
      );

      if (colorIndex != -1) {
        _selectedColorIndex = colorIndex;
      }

      _checklist.addAll(note.checklist);
      _checked.addAll(note.checklistChecked);

      while (_checked.length < _checklist.length) {
        _checked.add(false);
      }

      if (_checked.length > _checklist.length) {
        _checked.removeRange(_checklist.length, _checked.length);
      }

      _attachmentPath = note.attachmentPath;
      _attachmentName = note.attachmentName;
      _reminderDateTime = note.reminderDateTime;
      _drawingData = note.drawingPath;
    }

    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final categories = await NoteService.getCategories();

      if (!mounted) return;

      setState(() {
        _categories = List<String>.from(categories);

        if (!_categories.contains(_selectedCategory)) {
          _selectedCategory =
          _categories.isNotEmpty ? _categories.first : 'Study';
        }

        _loadingCategories = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _categories = ['Study'];
        _selectedCategory = 'Study';
        _loadingCategories = false;
      });
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _createCategory() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => const _TextEntryDialog(
        title: 'Create Category',
        hintText: 'Category name',
        buttonText: 'Create',
        capitalizeWords: true,
      ),
    );

    if (!mounted || result == null || result.trim().isEmpty) return;

    final category = result.trim();

    try {
      await NoteService.addCategory(category);
      await _loadCategories();

      if (!mounted) return;

      setState(() {
        if (!_categories.contains(category)) {
          _categories.add(category);
        }
        _selectedCategory = category;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Category created successfully')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create category: $e')),
      );
    }
  }

  List<String> _decodeAttachmentList(String? raw) {
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.map((item) => item.toString()).toList();
      }
    } catch (_) {
      // Older notes may store a single path instead of a JSON list.
    }

    return [raw];
  }

  Future<void> _pickImage() async {
    try {
      final images = await ImagePicker().pickMultiImage(
        imageQuality: 90,
      );

      if (images.isEmpty) return;

      final directory = await getApplicationDocumentsDirectory();
      final paths = _decodeAttachmentList(_attachmentPath);
      final names = _decodeAttachmentList(_attachmentName);

      for (final image in images) {
        final uniqueName =
            '${DateTime.now().microsecondsSinceEpoch}_${image.name}';
        final destination = File('${directory.path}/$uniqueName');

        await File(image.path).copy(destination.path);

        paths.add(destination.path);
        names.add(image.name);
      }

      if (!mounted) return;

      setState(() {
        _attachmentPath = jsonEncode(paths);
        _attachmentName = jsonEncode(names);
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not select images: $e')),
      );
    }
  }

  void _removeAttachment() {
    setState(() {
      _attachmentPath = null;
      _attachmentName = null;
    });
  }

  Future<void> _addChecklistItem() async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => const _TextEntryDialog(
        title: 'Add Checklist Item',
        hintText: 'Enter checklist item',
        buttonText: 'Add',
      ),
    );

    if (!mounted || result == null || result.trim().isEmpty) return;

    setState(() {
      _checklist.add(result.trim());
      _checked.add(false);
    });
  }

  Future<void> _editChecklistItem(int index) async {
    if (index < 0 || index >= _checklist.length) return;

    final result = await showDialog<String>(
      context: context,
      builder: (_) => _TextEntryDialog(
        title: 'Edit Checklist Item',
        hintText: 'Enter checklist item',
        buttonText: 'Update',
        initialText: _checklist[index],
      ),
    );

    if (!mounted || result == null || result.trim().isEmpty) return;
    if (index >= _checklist.length) return;

    setState(() {
      _checklist[index] = result.trim();
    });
  }

  void _deleteChecklistItem(int index) {
    setState(() {
      _checklist.removeAt(index);
      _checked.removeAt(index);
    });
  }

  Future<void> _pickReminder() async {
    final now = DateTime.now();
    var initialDate = _reminderDateTime ?? now;

    if (initialDate.isBefore(now)) {
      initialDate = now;
    }

    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: now,
      lastDate: DateTime(now.year + 10),
    );

    if (date == null || !mounted) return;

    final initialTime = _reminderDateTime != null
        ? TimeOfDay.fromDateTime(_reminderDateTime!)
        : TimeOfDay.now();

    final time = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );

    if (time == null || !mounted) return;

    setState(() {
      _reminderDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  void _removeReminder() {
    setState(() {
      _reminderDateTime = null;
    });
  }

  Future<void> _openDrawing() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => PaintDrawScreen(initialData: _drawingData),
      ),
    );

    if (!mounted || result == null) return;

    // An empty drawing means the user cleared the canvas and saved it.
    final decoded = _decodeDrawing(result);
    setState(() {
      _drawingData = decoded.isEmpty ? null : result;
    });
  }

  List<Map<String, dynamic>> _decodeDrawing(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } catch (_) {
      // Ignore invalid or legacy drawing data.
    }
    return [];
  }

  void _removeDrawing() {
    setState(() => _drawingData = null);
  }

  String _formatDateTime(DateTime dateTime) {
    final date =
        '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.year}';

    final hour = dateTime.hour == 0
        ? 12
        : dateTime.hour > 12
        ? dateTime.hour - 12
        : dateTime.hour;

    final minute = dateTime.minute.toString().padLeft(2, '0');
    final period = dateTime.hour >= 12 ? 'PM' : 'AM';

    return '$date at $hour:$minute $period';
  }

  Future<void> _saveNote() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (title.isEmpty && content.isEmpty && _checklist.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write something before saving.'),
        ),
      );
      return;
    }

    if (_saving) return;

    setState(() {
      _saving = true;
    });

    try {
      final color = _colors[_selectedColorIndex];

      if (widget.isEditing && widget.note != null) {
        final updatedNote = widget.note!.copyWith(
          title: title,
          content: content,
          category: _selectedCategory,
          updatedDate: DateTime.now(),
          accentColor: color,
          checklist: List<String>.from(_checklist),
          checklistChecked: List<bool>.from(_checked),
          attachmentPath: _attachmentPath,
          attachmentName: _attachmentName,
          reminderDateTime: _reminderDateTime,
          drawingPath: _drawingData ?? '',
          clearAttachment: _attachmentPath == null,
          clearReminder: _reminderDateTime == null,
        );

        await NoteService.updateNote(updatedNote);
      } else {
        await NoteService.createNote(
          title: title,
          content: content,
          category: _selectedCategory,
          color: color,
          checklist: List<String>.from(_checklist),
          checklistChecked: List<bool>.from(_checked),
          attachmentPath: _attachmentPath,
          attachmentName: _attachmentName,
          reminderDateTime: _reminderDateTime,
          drawingPath: _drawingData ?? '',
        );
      }

      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save note: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.isEditing && widget.note != null;
    final selectedColor = _colors[_selectedColorIndex];

    return Scaffold(
      backgroundColor: Color.lerp(
        Colors.white,
        selectedColor,
        0.08,
      ),
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Note' : 'Create Note'),
        actions: [
          TextButton.icon(
            onPressed: _saving ? null : _saveNote,
            icon: const Icon(Icons.check, color: AppColors.primary),
            label: Text(
              _saving ? 'Saving...' : 'Save',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _loadingCategories
                          ? const LinearProgressIndicator()
                          : DropdownButton<String>(
                        isExpanded: true,
                        value: _categories.contains(_selectedCategory)
                            ? _selectedCategory
                            : null,
                        hint: const Text('Category'),
                        underline: const SizedBox(),
                        items: _categories.map((category) {
                          return DropdownMenuItem<String>(
                            value: category,
                            child: Text(category),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value == null) return;

                          setState(() {
                            _selectedCategory = value;
                          });
                        },
                      ),
                    ),
                    IconButton(
                      tooltip: 'Create Category',
                      onPressed: _saving ? null : _createCategory,
                      icon: const Icon(Icons.create_new_folder_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text(
                      'Color:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 10),
                    ...List.generate(_colors.length, (index) {
                      final selected = _selectedColorIndex == index;

                      return GestureDetector(
                        onTap: _saving
                            ? null
                            : () {
                          setState(() {
                            _selectedColorIndex = index;
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.only(right: 8),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: _colors[index],
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(
                              color: Colors.white,
                              width: 3,
                            )
                                : null,
                            boxShadow: selected
                                ? [
                              BoxShadow(
                                color: _colors[index].withOpacity(0.5),
                                blurRadius: 5,
                              ),
                            ]
                                : null,
                          ),
                          child: selected
                              ? const Icon(
                            Icons.check,
                            color: Colors.white,
                            size: 16,
                          )
                              : null,
                        ),
                      );
                    }),
                  ],
                ),
                const Divider(height: 28),
                TextField(
                  controller: _titleController,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Enter note title...',
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Quick Checklist',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed:
                              _saving ? null : _addChecklistItem,
                              child: const Text('+ Add Item'),
                            ),
                          ],
                        ),
                        if (_checklist.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Text('No checklist items yet.'),
                          ),
                        ...List.generate(_checklist.length, (index) {
                          return CheckboxListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            value: _checked[index],
                            title: Text(
                              _checklist[index],
                              style: TextStyle(
                                decoration: _checked[index]
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            onChanged: _saving
                                ? null
                                : (value) {
                              setState(() {
                                _checked[index] = value ?? false;
                              });
                            },
                            secondary: PopupMenuButton<String>(
                              onSelected: (value) {
                                if (value == 'edit') {
                                  _editChecklistItem(index);
                                } else if (value == 'delete') {
                                  _deleteChecklistItem(index);
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _contentController,
                  maxLines: null,
                  minLines: 12,
                  keyboardType: TextInputType.multiline,
                  decoration: const InputDecoration(
                    hintText: 'Write your note here...',
                    border: InputBorder.none,
                  ),
                ),
                const SizedBox(height: 16),
                if (_attachmentPath != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.image),
                      title: Text(
                        '${_decodeAttachmentList(_attachmentName).length} image(s) attached',
                      ),
                      subtitle: Text(
                        _decodeAttachmentList(_attachmentName).join(', '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _saving ? null : _removeAttachment,
                      ),
                    ),
                  ),
                if (_drawingData != null && _drawingData!.isNotEmpty)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.draw_outlined),
                      title: const Text('Drawing attached'),
                      subtitle: const Text('You can redraw or remove it.'),
                      trailing: Wrap(
                        spacing: 0,
                        children: [
                          IconButton(
                            tooltip: 'Redraw',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: _saving ? null : _openDrawing,
                          ),
                          IconButton(
                            tooltip: 'Delete drawing',
                            icon: const Icon(Icons.delete_outline),
                            onPressed: _saving ? null : _removeDrawing,
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_reminderDateTime != null)
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.alarm),
                      title: const Text('Reminder'),
                      subtitle: Text(
                        _formatDateTime(_reminderDateTime!),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: _saving ? null : _removeReminder,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).dividerColor.withOpacity(0.1),
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  IconButton(
                    tooltip: 'Add Images',
                    icon: const Icon(Icons.image_outlined),
                    onPressed: _saving ? null : _pickImage,
                  ),
                  IconButton(
                    tooltip: 'Draw',
                    icon: const Icon(Icons.draw_outlined),
                    onPressed: _saving ? null : _openDrawing,
                  ),
                  IconButton(
                    tooltip: 'Checklist',
                    icon: const Icon(Icons.checklist),
                    onPressed: _saving ? null : _addChecklistItem,
                  ),
                  IconButton(
                    tooltip: 'Reminder',
                    icon: const Icon(Icons.alarm),
                    onPressed: _saving ? null : _pickReminder,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A self-contained dialog that owns its TextEditingController.
/// The controller is disposed only when the dialog widget is removed,
/// avoiding "TextEditingController was used after being disposed" errors.
class _TextEntryDialog extends StatefulWidget {
  final String title;
  final String hintText;
  final String buttonText;
  final String initialText;
  final bool capitalizeWords;

  const _TextEntryDialog({
    required this.title,
    required this.hintText,
    required this.buttonText,
    this.initialText = '',
    this.capitalizeWords = false,
  });

  @override
  State<_TextEntryDialog> createState() => _TextEntryDialogState();
}

class _TextEntryDialogState extends State<_TextEntryDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialText);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isNotEmpty) {
      Navigator.of(context).pop(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: widget.capitalizeWords
            ? TextCapitalization.words
            : TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(hintText: widget.hintText),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          child: Text(widget.buttonText),
        ),
      ],
    );
  }
}
