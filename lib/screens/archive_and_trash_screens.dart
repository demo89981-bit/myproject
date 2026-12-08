import 'package:flutter/material.dart';

import '../models/note_model.dart';
import '../services/note_service.dart';
import '../theme/app_theme.dart';
import 'view_note_screen.dart';


// ============================================================
// ARCHIVE SCREEN
// ============================================================

class ArchiveScreen extends StatefulWidget {
  const ArchiveScreen({
    super.key,
  });

  @override
  State<ArchiveScreen> createState() =>
      _ArchiveScreenState();
}

class _ArchiveScreenState
    extends State<ArchiveScreen> {
  List<Note> _notes = [];

  bool _loading = true;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _load();
  }

  // ============================================================
  // LOAD ARCHIVED NOTES
  // ============================================================

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final notes =
      await NoteService.getNotesForCurrentUser();

      if (!mounted) return;

      setState(() {
        _notes = notes
            .where(
              (note) =>
          note.isArchived &&
              !note.isDeleted,
        )
            .toList();

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Could not load archive: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // RESTORE
  // ============================================================

  Future<void> _restore(
      Note note) async {
    await NoteService.restoreNote(
      note,
    );

    await _load();
  }

  // ============================================================
  // DELETE
  // ============================================================

  Future<void> _delete(
      Note note) async {
    await NoteService.deleteNote(
      note,
    );

    await _load();
  }

  // ============================================================
  // OPEN
  // ============================================================

  Future<void> _openNote(
      Note note) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            ViewNoteScreen(
              note: note,
            ),
      ),
    );

    await _load();
  }

  // ============================================================
  // NOTE CARD
  // ============================================================

  Widget _buildItem(Note note) {
    return Card(
      margin:
      const EdgeInsets.only(
        bottom: 12,
      ),
      child: InkWell(
        borderRadius:
        BorderRadius.circular(
          16,
        ),
        onTap: () {
          _openNote(note);
        },
        child: Padding(
          padding:
          const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 6,
                    height: 40,
                    decoration:
                    BoxDecoration(
                      color:
                      note.accentColor,
                      borderRadius:
                      BorderRadius.circular(
                        8,
                      ),
                    ),
                  ),

                  const SizedBox(
                    width: 10,
                  ),

                  Expanded(
                    child: Text(
                      note.title.isEmpty
                          ? 'Untitled Note'
                          : note.title,
                      style:
                      const TextStyle(
                        fontWeight:
                        FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(
                height: 8,
              ),

              Text(
                note.content.isEmpty
                    ? 'No content'
                    : note.content,
                maxLines: 2,
                overflow:
                TextOverflow.ellipsis,
                style:
                const TextStyle(
                  color:
                  AppColors.textMuted,
                  fontSize: 13,
                ),
              ),

              const SizedBox(
                height: 8,
              ),

              Chip(
                label:
                Text(note.category),
                visualDensity:
                VisualDensity.compact,
              ),

              const SizedBox(
                height: 8,
              ),

              Row(
                mainAxisAlignment:
                MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () =>
                        _restore(note),
                    icon:
                    const Icon(
                      Icons.unarchive,
                    ),
                    label:
                    const Text(
                      'Restore',
                    ),
                  ),

                  TextButton.icon(
                    style: TextButton
                        .styleFrom(
                      foregroundColor:
                      AppColors.error,
                    ),
                    onPressed: () =>
                        _delete(note),
                    icon:
                    const Icon(
                      Icons.delete,
                    ),
                    label:
                    const Text(
                      'Delete',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text('Archive'),
        actions: [
          IconButton(
            icon:
            const Icon(
              Icons.refresh,
            ),
            onPressed: _load,
          ),
        ],
      ),

      body: _loading
          ? const Center(
        child:
        CircularProgressIndicator(),
      )
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding:
          const EdgeInsets.all(
            16,
          ),
          children: [
            const Text(
              'Keep old notes here without deleting them.',
              style: TextStyle(
                color:
                AppColors.textMuted,
              ),
            ),

            const SizedBox(
              height: 16,
            ),

            if (_notes.isEmpty)
              const Padding(
                padding:
                EdgeInsets.all(
                  60,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons
                          .archive_outlined,
                      size: 50,
                      color:
                      AppColors
                          .textMuted,
                    ),
                    SizedBox(
                      height: 12,
                    ),
                    Text(
                      'No archived notes.',
                      style:
                      TextStyle(
                        color:
                        AppColors
                            .textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._notes.map(
                _buildItem,
              ),
          ],
        ),
      ),
    );
  }
}


// ============================================================
// RECENTLY DELETED / TRASH
// ============================================================

class RecentlyDeletedScreen
    extends StatefulWidget {
  const RecentlyDeletedScreen({
    super.key,
  });

  @override
  State<RecentlyDeletedScreen>
  createState() =>
      _RecentlyDeletedScreenState();
}

class _RecentlyDeletedScreenState
    extends State<
        RecentlyDeletedScreen> {
  List<Note> _notes = [];

  bool _loading = true;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _load();
  }

  // ============================================================
  // LOAD TRASH
  // ============================================================

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final notes =
      await NoteService.getNotesForCurrentUser();

      if (!mounted) return;

      setState(() {
        _notes = notes
            .where(
              (note) =>
          note.isDeleted,
        )
            .toList();

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(
        SnackBar(
          content: Text(
            'Could not load trash: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // RESTORE
  // ============================================================

  Future<void> _restore(
      Note note) async {
    await NoteService
        .restoreDeletedNote(
      note,
    );

    await _load();
  }

  // ============================================================
  // PERMANENT DELETE
  // ============================================================

  Future<void> _permanentDelete(
      Note note) async {
    await NoteService
        .permanentlyDelete(
      note,
    );

    await _load();
  }

  // ============================================================
  // CONFIRM DELETE
  // ============================================================

  void _showDeleteConfirmation(
      Note note) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape:
          RoundedRectangleBorder(
            borderRadius:
            BorderRadius.circular(
              20,
            ),
          ),

          icon:
          const CircleAvatar(
            backgroundColor:
            Color(0xFFFFE4E6),
            radius: 28,
            child: Icon(
              Icons.delete_forever,
              color:
              AppColors.error,
              size: 28,
            ),
          ),

          title:
          const Text(
            'Delete Note Permanently?',
            textAlign:
            TextAlign.center,
            style: TextStyle(
              fontWeight:
              FontWeight.bold,
              fontSize: 18,
            ),
          ),

          content:
          const Text(
            'This note cannot be recovered after permanent deletion.',
            textAlign:
            TextAlign.center,
            style: TextStyle(
              color:
              AppColors.textMuted,
            ),
          ),

          actionsAlignment:
          MainAxisAlignment
              .spaceEvenly,

          actions: [
            OutlinedButton(
              onPressed: () =>
                  Navigator.pop(
                    ctx,
                  ),
              child:
              const Text(
                'Cancel',
              ),
            ),

            ElevatedButton(
              style:
              ElevatedButton.styleFrom(
                backgroundColor:
                AppColors.error,
                foregroundColor:
                Colors.white,
              ),
              onPressed: () async {
                Navigator.pop(
                  ctx,
                );

                await _permanentDelete(
                  note,
                );
              },
              child:
              const Text(
                'Delete Permanently',
              ),
            ),
          ],
        );
      },
    );
  }

  // ============================================================
  // TRASH CARD
  // ============================================================

  Widget _buildDeletedItem(
      Note note) {
    return Card(
      margin:
      const EdgeInsets.only(
        bottom: 12,
      ),
      child: Padding(
        padding:
        const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment:
          CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 6,
                  height: 40,
                  decoration:
                  BoxDecoration(
                    color:
                    AppColors.error,
                    borderRadius:
                    BorderRadius
                        .circular(
                      8,
                    ),
                  ),
                ),

                const SizedBox(
                  width: 10,
                ),

                Expanded(
                  child: Text(
                    note.title.isEmpty
                        ? 'Untitled Note'
                        : note.title,
                    style:
                    const TextStyle(
                      fontWeight:
                      FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(
              height: 8,
            ),

            Text(
              note.content.isEmpty
                  ? 'No content'
                  : note.content,
              maxLines: 2,
              overflow:
              TextOverflow.ellipsis,
              style:
              const TextStyle(
                color:
                AppColors.textMuted,
                fontSize: 13,
              ),
            ),

            const SizedBox(
              height: 12,
            ),

            Row(
              mainAxisAlignment:
              MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () =>
                      _restore(note),
                  icon:
                  const Icon(
                    Icons.restore,
                  ),
                  label:
                  const Text(
                    'Restore',
                  ),
                ),

                TextButton.icon(
                  style:
                  TextButton.styleFrom(
                    foregroundColor:
                    AppColors.error,
                  ),
                  onPressed: () =>
                      _showDeleteConfirmation(
                        note,
                      ),
                  icon:
                  const Icon(
                    Icons
                        .delete_forever,
                  ),
                  label:
                  const Text(
                    'Delete Permanently',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
        const Text(
          'Recently Deleted',
        ),
        actions: [
          IconButton(
            icon:
            const Icon(
              Icons.refresh,
            ),
            onPressed: _load,
          ),
        ],
      ),

      body: _loading
          ? const Center(
        child:
        CircularProgressIndicator(),
      )
          : RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding:
          const EdgeInsets.all(
            16,
          ),
          children: [
            const Text(
              'Deleted notes are kept here until you permanently delete or restore them.',
              style: TextStyle(
                color:
                AppColors.textMuted,
              ),
            ),

            const SizedBox(
              height: 16,
            ),

            if (_notes.isEmpty)
              const Padding(
                padding:
                EdgeInsets.all(
                  60,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons
                          .delete_outline,
                      size: 50,
                      color:
                      AppColors
                          .textMuted,
                    ),
                    SizedBox(
                      height: 12,
                    ),
                    Text(
                      'Trash is empty.',
                      style:
                      TextStyle(
                        color:
                        AppColors
                            .textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._notes.map(
                _buildDeletedItem,
              ),
          ],
        ),
      ),
    );
  }
}