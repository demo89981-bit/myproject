import 'package:flutter/material.dart';

import '../models/note_model.dart';
import '../services/note_service.dart';
import '../theme/app_theme.dart';
import 'create_note_screen.dart';
import 'view_note_screen.dart';

class AllNotesScreen extends StatefulWidget {
  const AllNotesScreen({
    super.key,
  });

  @override
  State<AllNotesScreen> createState() =>
      _AllNotesScreenState();
}

class _AllNotesScreenState extends State<AllNotesScreen> {
  // ============================================================
  // VARIABLES
  // ============================================================

  List<Note> _notes = [];

  bool _loading = true;

  final TextEditingController _searchController =
  TextEditingController();

  String _searchText = '';

  String _selectedFilter = 'All';

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // ============================================================
  // LOAD NOTES
  // ============================================================

  Future<void> _loadNotes() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      // IMPORTANT:
      // This loads notes only for the currently logged-in user.
      final notes = await NoteService.getNotesForCurrentUser();

      if (!mounted) return;

      setState(() {
        _notes = notes;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not load notes: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // FILTER NOTES
  // ============================================================

  List<Note> get _filteredNotes {
    List<Note> result = List<Note>.from(_notes);

    // ----------------------------------------------------------
    // FILTER
    // ----------------------------------------------------------

    if (_selectedFilter == 'Pinned') {
      result = result
          .where(
            (note) =>
        note.isPinned &&
            !note.isDeleted &&
            !note.isArchived,
      )
          .toList();
    } else if (_selectedFilter == 'Favorites') {
      result = result
          .where(
            (note) =>
        note.isFavorite &&
            !note.isDeleted &&
            !note.isArchived,
      )
          .toList();
    } else if (_selectedFilter == 'Archived') {
      result = result
          .where(
            (note) =>
        note.isArchived &&
            !note.isDeleted,
      )
          .toList();
    } else {
      result = result
          .where(
            (note) =>
        !note.isDeleted &&
            !note.isArchived,
      )
          .toList();
    }

    // ----------------------------------------------------------
    // SEARCH
    // ----------------------------------------------------------

    final query = _searchText.trim().toLowerCase();

    if (query.isNotEmpty) {
      result = result
          .where(
            (note) =>
        note.title
            .toLowerCase()
            .contains(query) ||
            note.content
                .toLowerCase()
                .contains(query) ||
            note.category
                .toLowerCase()
                .contains(query),
      )
          .toList();
    }

    return result;
  }

  // ============================================================
  // OPEN NOTE
  // ============================================================

  Future<void> _openNote(Note note) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ViewNoteScreen(
          note: note,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _loadNotes();
    }
  }

  // ============================================================
  // EDIT NOTE
  // ============================================================

  Future<void> _editNote(Note note) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateNoteScreen(
          isEditing: true,
          note: note,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _loadNotes();
    }
  }

  // ============================================================
  // PIN
  // ============================================================

  Future<void> _togglePinned(Note note) async {
    try {
      await NoteService.togglePinned(note);
      await _loadNotes();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not update pinned status: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // FAVORITE
  // ============================================================

  Future<void> _toggleFavorite(Note note) async {
    try {
      await NoteService.toggleFavorite(note);
      await _loadNotes();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not update favorite: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // DELETE
  // ============================================================

  Future<void> _deleteNote(Note note) async {
    try {
      await NoteService.deleteNote(note);

      await _loadNotes();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Note moved to trash.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not delete note: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // FILTER CHIP
  // ============================================================

  Widget _filterChip(String title) {
    final selected = _selectedFilter == title;

    return Padding(
      padding: const EdgeInsets.only(
        right: 8,
      ),
      child: ChoiceChip(
        label: Text(title),
        selected: selected,
        onSelected: (_) {
          setState(() {
            _selectedFilter = title;
          });
        },
      ),
    );
  }

  // ============================================================
  // NOTE CARD
  // ============================================================

  Widget _buildNoteCard(Note note) {
    return Card(
      margin: const EdgeInsets.only(
        bottom: 12,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          _openNote(note);
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              // ------------------------------------------------
              // TITLE ROW
              // ------------------------------------------------

              Row(
                children: [
                  Container(
                    width: 7,
                    height: 42,
                    decoration: BoxDecoration(
                      color: note.accentColor,
                      borderRadius:
                      BorderRadius.circular(10),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: Text(
                      note.title.isEmpty
                          ? 'Untitled Note'
                          : note.title,
                      maxLines: 1,
                      overflow:
                      TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight:
                        FontWeight.bold,
                      ),
                    ),
                  ),

                  // PIN
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints:
                    const BoxConstraints(),
                    icon: Icon(
                      note.isPinned
                          ? Icons.push_pin
                          : Icons.push_pin_outlined,
                      size: 20,
                      color: note.isPinned
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                    onPressed: () {
                      _togglePinned(note);
                    },
                  ),

                  const SizedBox(width: 10),

                  // FAVORITE
                  IconButton(
                    padding: EdgeInsets.zero,
                    constraints:
                    const BoxConstraints(),
                    icon: Icon(
                      note.isFavorite
                          ? Icons.favorite
                          : Icons.favorite_border,
                      size: 20,
                      color: note.isFavorite
                          ? Colors.red
                          : AppColors.textMuted,
                    ),
                    onPressed: () {
                      _toggleFavorite(note);
                    },
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // ------------------------------------------------
              // CONTENT
              // ------------------------------------------------

              Text(
                note.content.isEmpty
                    ? 'No content'
                    : note.content,
                maxLines: 3,
                overflow:
                TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 14),

              // ------------------------------------------------
              // BOTTOM ROW
              // ------------------------------------------------

              Row(
                children: [
                  Container(
                    padding:
                    const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: note.accentColor
                          .withOpacity(0.10),
                      borderRadius:
                      BorderRadius.circular(8),
                    ),
                    child: Text(
                      note.category,
                      style: TextStyle(
                        color: note.accentColor,
                        fontSize: 11,
                        fontWeight:
                        FontWeight.w600,
                      ),
                    ),
                  ),

                  const Spacer(),

                  // Attachment indicator
                  if (note.attachmentPath != null)
                    const Padding(
                      padding:
                      EdgeInsets.only(right: 8),
                      child: Icon(
                        Icons.attach_file,
                        size: 17,
                        color:
                        AppColors.textMuted,
                      ),
                    ),

                  // Reminder indicator
                  if (note.reminderDateTime != null)
                    const Padding(
                      padding:
                      EdgeInsets.only(right: 8),
                      child: Icon(
                        Icons.alarm,
                        size: 17,
                        color:
                        AppColors.textMuted,
                      ),
                    ),

                  Text(
                    _formatDate(note.date),
                    style: const TextStyle(
                      color:
                      AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),

                  PopupMenuButton<String>(
                    padding: EdgeInsets.zero,
                    onSelected: (value) {
                      if (value == 'edit') {
                        _editNote(note);
                      }

                      if (value == 'delete') {
                        _deleteNote(note);
                      }
                    },
                    itemBuilder: (context) {
                      return const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(
                            'Edit Note',
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            'Move to Trash',
                          ),
                        ),
                      ];
                    },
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
  // DATE
  // ============================================================

  String _formatDate(DateTime date) {
    final now = DateTime.now();

    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    }

    if (difference.inHours < 1) {
      return '${difference.inMinutes} min ago';
    }

    if (difference.inDays == 0) {
      return '${difference.inHours} hr ago';
    }

    if (difference.inDays == 1) {
      return 'Yesterday';
    }

    if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    }

    return '${date.day}/${date.month}/${date.year}';
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    String message;

    if (_selectedFilter == 'Pinned') {
      message = 'No pinned notes yet.';
    } else if (_selectedFilter == 'Favorites') {
      message = 'No favorite notes yet.';
    } else if (_selectedFilter == 'Archived') {
      message = 'No archived notes.';
    } else if (_searchText.isNotEmpty) {
      message = 'No notes found.';
    } else {
      message = 'No notes yet.';
    }

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primary
                    .withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.description_outlined,
                size: 40,
                color: AppColors.primary,
              ),
            ),

            const SizedBox(height: 16),

            Text(
              message,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'Create a note using the New Note button.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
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
    final notes = _filteredNotes;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'All Notes',
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh,
            ),
            onPressed: _loadNotes,
          ),
        ],
      ),

      body: Column(
        children: [
          // ------------------------------------------------------
          // SEARCH
          // ------------------------------------------------------

          Padding(
            padding:
            const EdgeInsets.fromLTRB(
              16,
              12,
              16,
              8,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchText = value;
                });
              },
              decoration: InputDecoration(
                hintText:
                'Search notes...',
                prefixIcon:
                const Icon(Icons.search),
                suffixIcon:
                _searchText.isNotEmpty
                    ? IconButton(
                  icon: const Icon(
                    Icons.clear,
                  ),
                  onPressed: () {
                    _searchController
                        .clear();

                    setState(() {
                      _searchText =
                      '';
                    });
                  },
                )
                    : null,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius:
                  BorderRadius.circular(16),
                  borderSide:
                  BorderSide.none,
                ),
              ),
            ),
          ),

          // ------------------------------------------------------
          // FILTERS
          // ------------------------------------------------------

          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection:
              Axis.horizontal,
              padding:
              const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              children: [
                _filterChip('All'),
                _filterChip('Pinned'),
                _filterChip('Favorites'),
                _filterChip('Archived'),
              ],
            ),
          ),

          // ------------------------------------------------------
          // NOTES
          // ------------------------------------------------------

          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadNotes,
              child: _loading
                  ? const Center(
                child:
                CircularProgressIndicator(),
              )
                  : notes.isEmpty
                  ? _buildEmptyState()
                  : ListView.builder(
                padding:
                const EdgeInsets
                    .fromLTRB(
                  16,
                  8,
                  16,
                  100,
                ),
                itemCount:
                notes.length,
                itemBuilder:
                    (context, index) {
                  return _buildNoteCard(
                    notes[index],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}