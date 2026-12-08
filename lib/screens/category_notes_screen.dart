import 'package:flutter/material.dart';

import '../models/note_model.dart';
import '../services/note_service.dart';
import '../theme/app_theme.dart';
import 'view_note_screen.dart';

class CategoryNotesScreen extends StatefulWidget {
  final String categoryName;

  const CategoryNotesScreen({
    super.key,
    required this.categoryName,
  });

  @override
  State<CategoryNotesScreen> createState() =>
      _CategoryNotesScreenState();
}

class _CategoryNotesScreenState
    extends State<CategoryNotesScreen> {
  // ============================================================
  // NOTES
  // ============================================================

  List<Note> _notes = [];

  bool _loading = true;

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadNotes();
  }

  // ============================================================
  // LOAD CATEGORY NOTES
  // ============================================================

  Future<void> _loadNotes() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final allNotes =
      await NoteService.getNotesForCurrentUser();

      final categoryNotes =
      allNotes.where(
            (note) {
          return note.category
              .trim()
              .toLowerCase() ==
              widget.categoryName
                  .trim()
                  .toLowerCase() &&
              !note.isDeleted &&
              !note.isArchived;
        },
      ).toList();

      if (!mounted) {
        return;
      }

      setState(() {
        _notes = categoryNotes;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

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
  // OPEN NOTE
  // ============================================================

  Future<void> _openNote(Note note) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewNoteScreen(
          note: note,
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    await _loadNotes();
  }

  // ============================================================
  // EMPTY STATE
  // ============================================================

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment:
          MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius:
                BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.description_outlined,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(
              height: 20,
            ),
            Text(
              'No notes in ${widget.categoryName}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(
              height: 8,
            ),
            const Text(
              'Create a note and select this category to see it here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
          ],
        ),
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
        borderRadius:
        BorderRadius.circular(16),
        onTap: () => _openNote(note),
        child: Padding(
          padding:
          const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment:
            CrossAxisAlignment.start,
            children: [
              // ==================================================
              // TITLE
              // ==================================================

              Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 7,
                    height: 42,
                    decoration:
                    BoxDecoration(
                      color: note.accentColor,
                      borderRadius:
                      BorderRadius.circular(
                        10,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 12,
                  ),
                  Expanded(
                    child: Text(
                      note.title.isEmpty
                          ? 'Untitled Note'
                          : note.title,
                      maxLines: 2,
                      overflow:
                      TextOverflow.ellipsis,
                      style:
                      const TextStyle(
                        fontSize: 16,
                        fontWeight:
                        FontWeight.bold,
                        color:
                        AppColors.textDark,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(
                height: 10,
              ),

              // ==================================================
              // CONTENT
              // ==================================================

              if (note.content
                  .trim()
                  .isNotEmpty)
                Text(
                  note.content,
                  maxLines: 3,
                  overflow:
                  TextOverflow.ellipsis,
                  style:
                  const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color:
                    AppColors.textMuted,
                  ),
                ),

              // ==================================================
              // CHECKLIST
              // ==================================================

              if (note.checklist.isNotEmpty) ...[
                const SizedBox(
                  height: 10,
                ),
                Row(
                  children: [
                    const Icon(
                      Icons
                          .checklist_rounded,
                      size: 17,
                      color:
                      AppColors.primary,
                    ),
                    const SizedBox(
                      width: 6,
                    ),
                    Text(
                      '${note.checklist.length} checklist item${note.checklist.length == 1 ? '' : 's'}',
                      style:
                      const TextStyle(
                        fontSize: 12,
                        color:
                        AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(
                height: 12,
              ),

              // ==================================================
              // BOTTOM INFORMATION
              // ==================================================

              Row(
                children: [
                  Container(
                    padding:
                    const EdgeInsets
                        .symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration:
                    BoxDecoration(
                      color:
                      AppColors.primaryLight,
                      borderRadius:
                      BorderRadius.circular(
                        8,
                      ),
                    ),
                    child: Text(
                      widget.categoryName,
                      style:
                      const TextStyle(
                        fontSize: 11,
                        fontWeight:
                        FontWeight.w600,
                        color:
                        AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const Spacer(),
                  if (note.isPinned)
                    const Padding(
                      padding:
                      EdgeInsets.only(
                        right: 8,
                      ),
                      child: Icon(
                        Icons.push_pin,
                        size: 17,
                        color:
                        AppColors.primary,
                      ),
                    ),
                  if (note.isFavorite)
                    const Icon(
                      Icons.favorite,
                      size: 17,
                      color:
                      AppColors.error,
                    ),
                  const SizedBox(
                    width: 8,
                  ),
                  const Icon(
                    Icons
                        .arrow_forward_ios,
                    size: 13,
                    color:
                    AppColors.textMuted,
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
        title: Text(
          widget.categoryName,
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
      body: RefreshIndicator(
        onRefresh: _loadNotes,
        child: _loading
            ? const Center(
          child:
          CircularProgressIndicator(),
        )
            : _notes.isEmpty
            ? ListView(
          physics:
          const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height:
              MediaQuery.of(context)
                  .size
                  .height *
                  0.30,
            ),
            _buildEmptyState(),
          ],
        )
            : ListView.builder(
          physics:
          const AlwaysScrollableScrollPhysics(),
          padding:
          const EdgeInsets.fromLTRB(
            16,
            16,
            16,
            30,
          ),
          itemCount:
          _notes.length,
          itemBuilder:
              (context, index) {
            return _buildNoteCard(
              _notes[index],
            );
          },
        ),
      ),
    );
  }
}