import 'package:flutter/material.dart';

import '../models/note_model.dart';
import '../services/note_service.dart';
import '../theme/app_theme.dart';
import 'category_notes_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({
    super.key,
  });

  @override
  CategoriesScreenState createState() =>
      CategoriesScreenState();
}

class CategoriesScreenState extends State<CategoriesScreen>  {
  // ============================================================
  // DATA
  // ============================================================

  List<String> _categories = [];

  List<Note> _notes = [];

  bool _loading = true;

  // ============================================================
  // SEARCH
  // ============================================================

  final TextEditingController _searchController =
  TextEditingController();

  String _searchText = '';

  // ============================================================
  // DEFAULT CATEGORY INFORMATION
  // ============================================================

  final Map<String, Map<String, dynamic>>
  _defaultCategoryInfo = {
    'Study': {
      'desc': 'Computer Science, ML, Mathematics',
      'icon': '📚',
      'color': Color(0xFF3B82F6),
    },
    'Personal': {
      'desc': 'Daily habits, journals, book lists',
      'icon': '👤',
      'color': Color(0xFF10B981),
    },
    'Work': {
      'desc': 'Projects, standups, sprint reviews',
      'icon': '💼',
      'color': Color(0xFF8B5CF6),
    },
    'Ideas': {
      'desc': 'App features, hackathon pitches',
      'icon': '💡',
      'color': Color(0xFFF59E0B),
    },
    'Important': {
      'desc': 'Exams, deadlines, important notes',
      'icon': '⭐',
      'color': Color(0xFFEF4444),
    },
  };

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _loadData();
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
  // LOAD CATEGORIES + NOTES
  // ============================================================

  Future<void> _loadData() async {
    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final categories =
      await NoteService.getCategories();

      final notes =
      await NoteService.getNotesForCurrentUser();

      if (!mounted) {
        return;
      }

      setState(() {
        _categories = categories;
        _notes = notes
            .where(
              (note) =>
          !note.isDeleted &&
              !note.isArchived,
        )
            .toList();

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
            'Could not load categories: $e',
          ),
        ),
      );
    }
  }
  Future<void> refresh() async {
    await _loadData();
  }

  // ============================================================
  // REFRESH
  // ============================================================

  Future<void> _refresh() async {
    await _loadData();
  }

  // ============================================================
  // COUNT NOTES
  // ============================================================

  int _countFor(String category) {
    return _notes
        .where(
          (note) =>
      note.category.trim().toLowerCase() ==
          category.trim().toLowerCase(),
    )
        .length;
  }

  // ============================================================
  // CATEGORY DESCRIPTION
  // ============================================================

  String _descriptionFor(String category) {
    final info =
    _defaultCategoryInfo[category];

    if (info != null) {
      return info['desc'] as String;
    }

    return 'Your custom notes and ideas';
  }

  // ============================================================
  // CATEGORY ICON
  // ============================================================

  String _iconFor(String category) {
    final info =
    _defaultCategoryInfo[category];

    if (info != null) {
      return info['icon'] as String;
    }

    return '📁';
  }

  // ============================================================
  // CATEGORY COLOR
  // ============================================================

  Color _colorFor(String category) {
    final info =
    _defaultCategoryInfo[category];

    if (info != null) {
      return info['color'] as Color;
    }

    return AppColors.primary;
  }

  // ============================================================
  // FILTERED CATEGORIES
  // ============================================================

  List<String> get _filteredCategories {
    if (_searchText.trim().isEmpty) {
      return _categories;
    }

    final search =
    _searchText.trim().toLowerCase();

    return _categories
        .where(
          (category) =>
          category.toLowerCase().contains(search),
    )
        .toList();
  }

  // ============================================================
  // OPEN CATEGORY
  // ============================================================

  Future<void> _openCategory(
      String category,
      ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryNotesScreen(
          categoryName: category,
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    await _loadData();
  }

  // ============================================================
  // ADD CATEGORY
  // ============================================================

  Future<void> _showAddCategoryDialog() async {
    final controller = TextEditingController();
    bool dialogClosing = false;

    final result = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        void closeDialog([String? value]) {
          if (dialogClosing) return;
          dialogClosing = true;
          Navigator.of(dialogContext).pop(value);
        }

        return AlertDialog(
          title: const Text('Add Category'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Enter category name',
              prefixIcon: const Icon(Icons.folder_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => closeDialog(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final name = controller.text.trim();
                if (name.isNotEmpty) {
                  closeDialog(name);
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.dispose();
    });

    if (!mounted || result == null || result.trim().isEmpty) {
      return;
    }

    final name = result.trim();

    // Check duplicate locally first.
    final alreadyExists =
    _categories.any(
          (category) =>
      category.toLowerCase() ==
          name.toLowerCase(),
    );

    if (alreadyExists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This category already exists.',
          ),
        ),
      );

      return;
    }

    try {
      await NoteService.addCategory(name);

      if (!mounted) {
        return;
      }

      // Immediately add it to the UI.
      setState(() {
        _categories.add(name);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$name category added.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not add category: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // DELETE CATEGORY
  // ============================================================

  Future<void> _deleteCategory(
      String category,
      ) async {
    // Default categories are protected by the backend.
    final isDefault =
    NoteService.defaultCategories.any(
          (item) =>
      item.toLowerCase() ==
          category.toLowerCase(),
    );

    if (isDefault) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Default categories cannot be deleted.',
          ),
        ),
      );

      return;
    }

    final noteCount =
    _countFor(category);

    // ==========================================================
    // ASK CONFIRMATION IF CATEGORY HAS NOTES
    // ==========================================================

    if (noteCount > 0) {
      final shouldDelete =
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text(
              'Category has notes',
            ),
            content: Text(
              'The "$category" category has '
                  '$noteCount note${noteCount == 1 ? '' : 's'}.\n\n'
                  'Do you want to delete this category?',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(
                    dialogContext,
                    false,
                  );
                },
                child: const Text(
                  'Cancel',
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  AppColors.error,
                  foregroundColor:
                  Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(
                    dialogContext,
                    true,
                  );
                },
                child: const Text(
                  'Delete',
                ),
              ),
            ],
          );
        },
      );

      if (shouldDelete != true) {
        return;
      }
    } else {
      // ========================================================
      // NORMAL CONFIRMATION IF THERE ARE NO NOTES
      // ========================================================

      final shouldDelete =
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text(
              'Delete Category?',
            ),
            content: Text(
              'Are you sure you want to delete '
                  '"$category"?',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(
                    dialogContext,
                    false,
                  );
                },
                child: const Text(
                  'Cancel',
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                  AppColors.error,
                  foregroundColor:
                  Colors.white,
                ),
                onPressed: () {
                  Navigator.pop(
                    dialogContext,
                    true,
                  );
                },
                child: const Text(
                  'Delete',
                ),
              ),
            ],
          );
        },
      );

      if (shouldDelete != true) {
        return;
      }
    }

    // ============================================================
    // DELETE FROM SERVER
    // ============================================================

    try {
      await NoteService.deleteCategory(
        category,
      );

      if (!mounted) {
        return;
      }

      // ========================================================
      // REMOVE IMMEDIATELY FROM UI
      // ========================================================

      setState(() {
        _categories.removeWhere(
              (item) =>
          item.toLowerCase() ==
              category.toLowerCase(),
        );

        // Remove the notes from this category
        // from the local category count.
        _notes.removeWhere(
              (note) =>
          note.category.trim().toLowerCase() ==
              category.trim().toLowerCase(),
        );
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$category category deleted.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not delete category: $e',
          ),
        ),
      );
    }
  }

  // ============================================================
  // CATEGORY MENU
  // ============================================================

  void _showCategoryMenu(
      String category,
      ) {
    final isDefault =
    NoteService.defaultCategories.any(
          (item) =>
      item.toLowerCase() ==
          category.toLowerCase(),
    );

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize:
            MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.folder_open_outlined,
                ),
                title: Text(
                  'Open $category',
                ),
                onTap: () {
                  Navigator.pop(
                    sheetContext,
                  );

                  _openCategory(category);
                },
              ),
              if (!isDefault)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                  title: const Text(
                    'Delete Category',
                    style: TextStyle(
                      color: AppColors.error,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(
                      sheetContext,
                    );

                    _deleteCategory(
                      category,
                    );
                  },
                ),
              const SizedBox(
                height: 8,
              ),
            ],
          ),
        );
      },
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final categories =
        _filteredCategories;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Notebooks & Categories',
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.refresh,
            ),
            onPressed: _refresh,
          ),
          IconButton(
            icon: const Icon(
              Icons.add,
            ),
            onPressed:
            _showAddCategoryDialog,
          ),
        ],
      ),
      body: _loading
          ? const Center(
        child:
        CircularProgressIndicator(),
      )
          : RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics:
          const AlwaysScrollableScrollPhysics(),
          padding:
          const EdgeInsets.all(16),
          children: [
            // ==================================================
            // SEARCH
            // ==================================================

            TextField(
              controller:
              _searchController,
              onChanged: (value) {
                setState(() {
                  _searchText =
                      value;
                });
              },
              decoration:
              InputDecoration(
                hintText:
                'Filter categories or tags...',
                prefixIcon:
                const Icon(
                  Icons.search,
                ),
                suffixIcon:
                _searchText
                    .isNotEmpty
                    ? IconButton(
                  icon:
                  const Icon(
                    Icons.clear,
                  ),
                  onPressed:
                      () {
                    _searchController
                        .clear();

                    setState(
                          () {
                        _searchText =
                        '';
                      },
                    );
                  },
                )
                    : null,
                filled: true,
                border:
                OutlineInputBorder(
                  borderRadius:
                  BorderRadius
                      .circular(
                    16,
                  ),
                  borderSide:
                  BorderSide.none,
                ),
              ),
            ),

            const SizedBox(
              height: 16,
            ),

            // ==================================================
            // EMPTY STATE
            // ==================================================

            if (categories.isEmpty)
              Padding(
                padding:
                const EdgeInsets
                    .symmetric(
                  vertical: 70,
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons
                          .folder_open_outlined,
                      size: 60,
                      color: AppColors
                          .textMuted
                          .withOpacity(
                        0.5,
                      ),
                    ),
                    const SizedBox(
                      height: 16,
                    ),
                    const Text(
                      'No categories found',
                      style:
                      TextStyle(
                        fontSize: 17,
                        fontWeight:
                        FontWeight
                            .bold,
                      ),
                    ),
                    const SizedBox(
                      height: 6,
                    ),
                    const Text(
                      'Add a category to organize your notes.',
                      textAlign:
                      TextAlign
                          .center,
                      style:
                      TextStyle(
                        color: AppColors
                            .textMuted,
                      ),
                    ),
                  ],
                ),
              ),

            // ==================================================
            // CATEGORY LIST
            // ==================================================

            ...categories.map(
                  (category) {
                final count =
                _countFor(
                  category,
                );

                final color =
                _colorFor(
                  category,
                );

                final icon =
                _iconFor(
                  category,
                );

                final desc =
                _descriptionFor(
                  category,
                );

                return Card(
                  margin:
                  const EdgeInsets
                      .only(
                    bottom: 12,
                  ),
                  child: ListTile(
                    contentPadding:
                    const EdgeInsets
                        .all(
                      12,
                    ),
                    onTap: () =>
                        _openCategory(
                          category,
                        ),
                    onLongPress: () =>
                        _showCategoryMenu(
                          category,
                        ),
                    leading:
                    Container(
                      width: 48,
                      height: 48,
                      alignment:
                      Alignment
                          .center,
                      decoration:
                      BoxDecoration(
                        color: color
                            .withOpacity(
                          0.15,
                        ),
                        borderRadius:
                        BorderRadius
                            .circular(
                          12,
                        ),
                      ),
                      child: Text(
                        icon,
                        style:
                        const TextStyle(
                          fontSize: 22,
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child:
                          Text(
                            category,
                            overflow:
                            TextOverflow
                                .ellipsis,
                            style:
                            const TextStyle(
                              fontWeight:
                              FontWeight
                                  .bold,
                              fontSize:
                              16,
                            ),
                          ),
                        ),
                        const SizedBox(
                          width: 8,
                        ),
                        Container(
                          padding:
                          const EdgeInsets
                              .symmetric(
                            horizontal:
                            6,
                            vertical:
                            2,
                          ),
                          decoration:
                          BoxDecoration(
                            color: AppColors
                                .bgLight,
                            borderRadius:
                            BorderRadius
                                .circular(
                              6,
                            ),
                          ),
                          child: Text(
                            '$count Notes',
                            style:
                            const TextStyle(
                              fontSize:
                              11,
                              color: AppColors
                                  .textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle:
                    Padding(
                      padding:
                      const EdgeInsets
                          .only(
                        top: 3,
                      ),
                      child: Text(
                        desc,
                        style:
                        const TextStyle(
                          fontSize:
                          12,
                        ),
                      ),
                    ),
                    trailing:
                    const Icon(
                      Icons
                          .arrow_forward_ios,
                      size: 14,
                      color: AppColors
                          .textMuted,
                    ),
                  ),
                );
              },
            ),

            const SizedBox(
              height: 12,
            ),

            // ==================================================
            // ADD CATEGORY BUTTON
            // ==================================================

            OutlinedButton.icon(
              style: OutlinedButton
                  .styleFrom(
                padding:
                const EdgeInsets
                    .symmetric(
                  vertical: 16,
                ),
                shape:
                RoundedRectangleBorder(
                  borderRadius:
                  BorderRadius
                      .circular(
                    14,
                  ),
                ),
              ),
              icon:
              const Icon(
                Icons
                    .create_new_folder_outlined,
              ),
              label:
              const Text(
                '+ Add Category',
              ),
              onPressed:
              _showAddCategoryDialog,
            ),

            const SizedBox(
              height: 30,
            ),
          ],
        ),
      ),
    );
  }
}