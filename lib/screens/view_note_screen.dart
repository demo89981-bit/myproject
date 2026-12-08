import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/note_model.dart';
import '../services/note_service.dart';
import '../theme/app_theme.dart';
import 'create_note_screen.dart';
import 'paint_draw_screen.dart';

class ViewNoteScreen extends StatefulWidget {
  final Note note;

  const ViewNoteScreen({
    super.key,
    required this.note,
  });

  @override
  State<ViewNoteScreen> createState() => _ViewNoteScreenState();
}

class _ViewNoteScreenState extends State<ViewNoteScreen> {
  late Note _note;
  bool _updatingMedia = false;
  bool _loadingNote = false;

  @override
  void initState() {
    super.initState();
    _note = widget.note;
  }

  Future<void> _reloadNote() async {
    if (_loadingNote) return;

    setState(() {
      _loadingNote = true;
    });

    try {
      final notes = await NoteService.getNotesForCurrentUser();

      final matches = notes.where(
            (note) => note.id == _note.id,
      );

      if (matches.isNotEmpty && mounted) {
        setState(() {
          _note = matches.first;
        });
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not refresh note: $error'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _loadingNote = false;
        });
      }
    }
  }

  Future<void> _editNote() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateNoteScreen(
          isEditing: true,
          note: _note,
        ),
      ),
    );

    if (!mounted) return;

    // Reload the note after the editor returns.
    // This refreshes the image, drawing, checklist and text.
    if (result == true) {
      await _reloadNote();
    }
  }

  Future<void> _toggleFavorite() async {
    try {
      await NoteService.toggleFavorite(_note);

      if (mounted) {
        await _reloadNote();
      }
    } catch (error) {
      _showError('Could not update favorite: $error');
    }
  }

  Future<void> _togglePinned() async {
    try {
      await NoteService.togglePinned(_note);

      if (mounted) {
        await _reloadNote();
      }
    } catch (error) {
      _showError('Could not update pin: $error');
    }
  }

  Future<void> _archive() async {
    try {
      await NoteService.archiveNote(_note);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note archived.'),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      _showError('Could not archive note: $error');
    }
  }

  Future<void> _delete() async {
    try {
      await NoteService.deleteNote(_note);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Note moved to trash.'),
        ),
      );

      Navigator.pop(context, true);
    } catch (error) {
      _showError('Could not delete note: $error');
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  Future<void> _toggleChecklist(
      int index,
      bool value,
      ) async {
    if (index < 0 || index >= _note.checklist.length) {
      return;
    }

    final checked = List<bool>.generate(
      _note.checklist.length,
          (i) => i < _note.checklistChecked.length
          ? _note.checklistChecked[i]
          : false,
    );

    checked[index] = value;

    final previousNote = _note;

    final updated = _note.copyWith(
      checklistChecked: checked,
      updatedDate: DateTime.now(),
    );

    setState(() {
      _note = updated;
    });

    try {
      await NoteService.updateNote(updated);
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _note = previousNote;
      });

      _showError('Could not update checklist: $error');
    }
  }

  List<String> _decodeList(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is List) {
        return decoded
            .map((item) => item.toString())
            .toList();
      }
    } catch (_) {
      // Support older notes containing one plain file path.
    }

    return [raw];
  }

  Future<bool> _updateMedia({
    String? attachmentPath,
    String? attachmentName,
    String? drawingPath,
  }) async {
    if (_updatingMedia) return false;

    setState(() {
      _updatingMedia = true;
    });

    final updated = _note.copyWith(
      attachmentPath: attachmentPath ?? _note.attachmentPath,
      attachmentName: attachmentName ?? _note.attachmentName,
      drawingPath: drawingPath ?? _note.drawingPath,
      updatedDate: DateTime.now(),
    );

    try {
      await NoteService.updateNote(updated);

      if (mounted) {
        setState(() {
          _note = updated;
        });
      }

      return true;
    } catch (error) {
      _showError('Could not save changes: $error');
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _updatingMedia = false;
        });
      }
    }
  }

  Future<void> _deleteImageAt(int index) async {
    final paths = _decodeList(_note.attachmentPath);
    final names = _decodeList(_note.attachmentName);

    if (index < 0 || index >= paths.length) {
      return;
    }

    final removedPath = paths.removeAt(index);

    if (index < names.length) {
      names.removeAt(index);
    }

    final saved = await _updateMedia(
      attachmentPath: paths.isEmpty ? '' : jsonEncode(paths),
      attachmentName: names.isEmpty ? '' : jsonEncode(names),
    );

    if (!saved) return;

    // Remove the local file after the note has been updated successfully.
    try {
      final file = File(removedPath);

      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // The attachment reference has already been removed from the note.
    }
  }

  Future<void> _deleteDrawing() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete drawing?'),
          content: const Text(
            'This drawing will be removed from this note.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    await _updateMedia(
      drawingPath: '',
    );
  }

  Future<void> _redrawDrawing() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => PaintDrawScreen(
          initialData: _note.drawingPath,
        ),
      ),
    );

    if (!mounted || result == null) return;

    var hasStrokes = false;

    try {
      final decoded = jsonDecode(result);

      hasStrokes = decoded is List &&
          decoded.any((item) => item != null);
    } catch (_) {
      hasStrokes = result.trim().isNotEmpty;
    }

    await _updateMedia(
      drawingPath: hasStrokes ? result : '',
    );
  }

  Future<void> _showDrawing() async {
    final raw = _note.drawingPath;

    if (raw == null || raw.isEmpty) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final size = MediaQuery.of(dialogContext).size;

        return Dialog(
          insetPadding: const EdgeInsets.all(10),
          child: SizedBox(
            width: size.width,
            height: size.height * 0.86,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    8,
                    8,
                    8,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Saved Drawing',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Redraw',
                        onPressed: _updatingMedia
                            ? null
                            : () async {
                          Navigator.pop(dialogContext);
                          await _redrawDrawing();
                        },
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: 'Delete drawing',
                        onPressed: _updatingMedia
                            ? null
                            : () async {
                          Navigator.pop(dialogContext);
                          await _deleteDrawing();
                        },
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    color: Theme.of(dialogContext)
                        .scaffoldBackgroundColor,
                    padding: const EdgeInsets.all(8),
                    child: CustomPaint(
                      painter: _DrawingPreviewPainter(
                        _parseDrawing(raw),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _updatingMedia
                              ? null
                              : () async {
                            Navigator.pop(dialogContext);
                            await _deleteDrawing();
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: _updatingMedia
                              ? null
                              : () async {
                            Navigator.pop(dialogContext);
                            await _redrawDrawing();
                          },
                          icon: const Icon(Icons.draw_outlined),
                          label: const Text('Redraw'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<_PreviewStrokePoint?> _parseDrawing(String? raw) {
    if (raw == null || raw.isEmpty) {
      return [];
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        return [];
      }

      return decoded.map<_PreviewStrokePoint?>((item) {
        if (item == null || item is! Map) {
          return null;
        }

        final map = Map<String, dynamic>.from(item);

        final x = (map['x'] as num?)?.toDouble();
        final y = (map['y'] as num?)?.toDouble();

        if (x == null || y == null) {
          return null;
        }

        return _PreviewStrokePoint(
          Offset(x, y),
          Color(
            (map['color'] as num?)?.toInt() ??
                Colors.black.value,
          ),
          (map['width'] as num?)?.toDouble() ?? 4,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}/${dateTime.month}/${dateTime.year} '
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildAttachments() {
    final paths = _decodeList(_note.attachmentPath);

    if (paths.isEmpty) {
      return const SizedBox.shrink();
    }

    final names = _decodeList(_note.attachmentName);
    final existing = <MapEntry<int, String>>[];

    for (var i = 0; i < paths.length; i++) {
      if (File(paths[i]).existsSync()) {
        existing.add(MapEntry(i, paths[i]));
      }
    }

    if (existing.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text(
          'Images',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 10),
        ...existing.map((entry) {
          final originalIndex = entry.key;
          final path = entry.value;

          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: GestureDetector(
                    onTap: () {
                      showDialog<void>(
                        context: context,
                        builder: (_) {
                          return Dialog(
                            child: InteractiveViewer(
                              child: Image.file(
                                File(path),
                                fit: BoxFit.contain,
                              ),
                            ),
                          );
                        },
                      );
                    },
                    child: Image.file(
                      File(path),
                      width: double.infinity,
                      height: 220,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        originalIndex < names.length
                            ? names[originalIndex]
                            : 'Image',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete image',
                      onPressed: _updatingMedia
                          ? null
                          : () => _deleteImageAt(originalIndex),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDrawingCard() {
    final raw = _note.drawingPath;

    if (raw == null || raw.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text(
          'Drawing',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              InkWell(
                onTap: _showDrawing,
                child: SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _DrawingPreviewPainter(
                      _parseDrawing(raw),
                    ),
                    child: const Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                        padding: EdgeInsets.all(8),
                        child: Icon(Icons.open_in_full),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Tap drawing to view full size',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Redraw',
                      onPressed: _updatingMedia
                          ? null
                          : _redrawDrawing,
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: 'Delete drawing',
                      onPressed: _updatingMedia
                          ? null
                          : _deleteDrawing,
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChecklist() {
    if (_note.checklist.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text(
          'Checklist',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        ...List.generate(_note.checklist.length, (index) {
          final checked = index < _note.checklistChecked.length
              ? _note.checklistChecked[index]
              : false;

          return CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: checked,
            title: Text(
              _note.checklist[index],
              style: TextStyle(
                decoration: checked
                    ? TextDecoration.lineThrough
                    : TextDecoration.none,
              ),
            ),
            onChanged: (value) {
              _toggleChecklist(index, value ?? false);
            },
          );
        }),
      ],
    );
  }

  Widget _buildReminder() {
    final reminder = _note.reminderDateTime;

    if (reminder == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.alarm,
              color: AppColors.primary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Reminder',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _formatDateTime(reminder),
                    style: const TextStyle(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _note.title.isEmpty ? 'Note' : _note.title,
        ),
        actions: [
          if (_loadingNote)
            const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ),
            ),
          IconButton(
            tooltip: 'Favorite',
            icon: Icon(
              _note.isFavorite
                  ? Icons.favorite
                  : Icons.favorite_border,
              color: _note.isFavorite ? Colors.red : null,
            ),
            onPressed: _toggleFavorite,
          ),
          IconButton(
            tooltip: 'Pin',
            icon: Icon(
              _note.isPinned
                  ? Icons.push_pin
                  : Icons.push_pin_outlined,
              color: _note.isPinned ? AppColors.primary : null,
            ),
            onPressed: _togglePinned,
          ),
          IconButton(
            tooltip: 'Edit note',
            icon: const Icon(Icons.edit_outlined),
            onPressed: _editNote,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Chip(
                label: Text('📚 ${_note.category}'),
              ),
              if (_note.isPinned)
                const Chip(
                  label: Text('📌 Pinned'),
                ),
              if (_note.isFavorite)
                const Chip(
                  label: Text('❤️ Favorite'),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _note.title.isEmpty
                ? 'Untitled Note'
                : _note.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Created: ${_formatDateTime(_note.date)}',
            style: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            _note.content.isEmpty
                ? 'No content'
                : _note.content,
            style: const TextStyle(
              fontSize: 15,
              height: 1.5,
            ),
          ),
          _buildChecklist(),
          _buildReminder(),
          _buildAttachments(),
          _buildDrawingCard(),
          const SizedBox(height: 100),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                    ),
                  ),
                  icon: const Icon(Icons.edit),
                  label: const Text('Edit Note'),
                  onPressed: _editNote,
                ),
              ),
              const SizedBox(width: 10),
              OutlinedButton(
                onPressed: _archive,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(14),
                ),
                child: const Icon(Icons.archive_outlined),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _delete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.error,
                  padding: const EdgeInsets.all(14),
                ),
                child: const Icon(Icons.delete_outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PreviewStrokePoint {
  final Offset point;
  final Color color;
  final double width;

  const _PreviewStrokePoint(
      this.point,
      this.color,
      this.width,
      );
}

class _DrawingPreviewPainter extends CustomPainter {
  final List<_PreviewStrokePoint?> points;

  _DrawingPreviewPainter(this.points);

  @override
  void paint(Canvas canvas, Size size) {
    final valid = points
        .whereType<_PreviewStrokePoint>()
        .toList();

    if (valid.isEmpty || size.isEmpty) {
      return;
    }

    final minX = valid
        .map((point) => point.point.dx)
        .reduce((a, b) => a < b ? a : b);

    final maxX = valid
        .map((point) => point.point.dx)
        .reduce((a, b) => a > b ? a : b);

    final minY = valid
        .map((point) => point.point.dy)
        .reduce((a, b) => a < b ? a : b);

    final maxY = valid
        .map((point) => point.point.dy)
        .reduce((a, b) => a > b ? a : b);

    final drawingWidth = (maxX - minX)
        .abs()
        .clamp(1.0, double.infinity)
        .toDouble();

    final drawingHeight = (maxY - minY)
        .abs()
        .clamp(1.0, double.infinity)
        .toDouble();

    const padding = 16.0;

    final scaleX = ((size.width - padding * 2) / drawingWidth)
        .clamp(0.01, double.infinity)
        .toDouble();

    final scaleY = ((size.height - padding * 2) / drawingHeight)
        .clamp(0.01, double.infinity)
        .toDouble();

    final scale = scaleX < scaleY ? scaleX : scaleY;

    final contentWidth = drawingWidth * scale;
    final contentHeight = drawingHeight * scale;

    final offsetX = (size.width - contentWidth) / 2;
    final offsetY = (size.height - contentHeight) / 2;

    Offset transform(Offset point) {
      return Offset(
        offsetX + (point.dx - minX) * scale,
        offsetY + (point.dy - minY) * scale,
      );
    }

    for (var i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];

      if (current == null || next == null) {
        continue;
      }

      final paint = Paint()
        ..color = current.color
        ..strokeWidth = (current.width * scale)
            .clamp(1.0, 12.0)
            .toDouble()
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        transform(current.point),
        transform(next.point),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(
      covariant _DrawingPreviewPainter oldDelegate,
      ) {
    return true;
  }
}