import 'package:flutter/material.dart';

import '../models/note_model.dart';
import '../services/auth_service.dart';
import '../services/note_service.dart';
import '../theme/app_theme.dart';
import 'profile_screen.dart';
import 'view_note_screen.dart';

class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => HomeDashboardScreenState();
}

class HomeDashboardScreenState extends State<HomeDashboardScreen> {
  List<Note> _notes = [];
  Map<String, dynamic>? _user;
  bool _loading = true;

  //recent
  bool _isLoadingData = false;

  final TextEditingController _searchController = TextEditingController();
  String _searchText = '';
  String _filter = 'All';
  String _sort = 'Newest';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() => _searchText = _searchController.text);
    });
    NoteService.notesChanged.addListener(_onNotesChanged);
    _loadData();
  }

  void _onNotesChanged() {
    if (mounted) {
      _loadData();
    }
  }

  @override
  void dispose() {
    NoteService.notesChanged.removeListener(_onNotesChanged);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> refresh() => _loadData();

  // Future<void> _loadData() async {
  //   try {
  //     final user = await AuthService.currentUser();
  //     final notes = await NoteService.getNotes();
  //
  //     if (!mounted) return;
  //     setState(() {
  //       _user = user;
  //       _notes = notes;
  //       _loading = false;
  //     });
  //   } catch (_) {
  //     if (!mounted) return;
  //     setState(() => _loading = false);
  //   }
  // }

  Future<void> _loadData() async {
    // Prevent overlapping requests.
    if (_isLoadingData) return;

    _isLoadingData = true;

    try {
      final results = await Future.wait([
        AuthService.currentUser(),
        NoteService.getNotes(),
      ]);

      if (!mounted) return;

      setState(() {
        _user = results[0] as Map<String, dynamic>?;
        _notes = results[1] as List<Note>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
      });

      debugPrint('Home screen loading error: $e');
    } finally {
      _isLoadingData = false;
    }
  }

  List<Note> get _visibleNotes {
    final query = _searchText.trim().toLowerCase();

    final result = _notes.where((note) {
      if (note.isDeleted) return false;
      if (_filter == 'All' && note.isArchived) return false;
      if (_filter == 'Pinned' && (!note.isPinned || note.isArchived)) return false;
      if (_filter == 'Favorites' && (!note.isFavorite || note.isArchived)) return false;
      if (_filter == 'Archived' && !note.isArchived) return false;

      if (query.isEmpty) return true;

      return note.title.toLowerCase().contains(query) ||
          note.content.toLowerCase().contains(query) ||
          note.category.toLowerCase().contains(query);
    }).toList();

    if (_sort == 'Oldest') {
      result.sort((a, b) => a.updatedDate.compareTo(b.updatedDate));
    } else if (_sort == 'Title A-Z') {
      result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    } else {
      result.sort((a, b) => b.updatedDate.compareTo(a.updatedDate));
    }

    return result;
  }

  List<Note> get _pinnedNotes =>
      _visibleNotes.where((note) => note.isPinned).take(5).toList();

  Future<void> _openProfile() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ProfileScreen()),
    );
    if (changed == true || mounted) {
      await _loadData();
    }
  }

  Future<void> _showFilters() async {
    final result = await showModalBottomSheet<Map<String, String>>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        String filter = _filter;
        String sort = _sort;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Filter notes',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: ['All', 'Pinned', 'Favorites', 'Archived'].map((item) {
                        return ChoiceChip(
                          label: Text(item),
                          selected: filter == item,
                          onSelected: (_) => setSheetState(() => filter = item),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    const Text('Sort by',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: sort,
                      decoration: const InputDecoration(
                        filled: true,
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Newest', child: Text('Newest first')),
                        DropdownMenuItem(value: 'Oldest', child: Text('Oldest first')),
                        DropdownMenuItem(value: 'Title A-Z', child: Text('Title A-Z')),
                      ],
                      onChanged: (value) {
                        if (value != null) setSheetState(() => sort = value);
                      },
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(
                          sheetContext,
                          {'filter': filter, 'sort': sort},
                        ),
                        child: const Text('Apply'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result != null && mounted) {
      setState(() {
        _filter = result['filter'] ?? 'All';
        _sort = result['sort'] ?? 'Newest';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final name = _user?['name']?.toString() ?? 'Student';
    final visible = _visibleNotes;
    final pinned = _pinnedNotes;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.menu_book, color: Colors.white, size: 20),
          ),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('SMART NOTES+',
                style: TextStyle(fontSize: 10, color: AppColors.primary, letterSpacing: .5)),
            Text('Home', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Profile',
            icon: const CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.primaryLight,
              child: Icon(Icons.person, color: AppColors.primary),
            ),
            onPressed: _openProfile,
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1E3A8A), Color(0xFF1D4ED8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('• WORKSPACE ACTIVE',
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                              fontWeight: FontWeight.bold)),
                      Icon(Icons.auto_awesome, color: Colors.amberAccent, size: 20),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text('Hello, $name 👋',
                      style: const TextStyle(
                          color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('You have ${visible.length} notes.',
                      style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildMetric('Notes', '${visible.length}'),
                      _buildMetric('Pinned', '${visible.where((n) => n.isPinned).length}'),
                      _buildMetric(
                          'Categories', '${visible.map((n) => n.category).toSet().length}'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search notes, tags, summaries...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchText.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: _searchController.clear,
                            )
                          : null,
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Filter and sort',
                  onPressed: _showFilters,
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
            if (_filter != 'All' || _sort != 'Newest')
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  children: [
                    if (_filter != 'All')
                      Chip(
                        label: Text(_filter),
                        onDeleted: () => setState(() => _filter = 'All'),
                      ),
                    if (_sort != 'Newest')
                      Chip(
                        label: Text(_sort),
                        onDeleted: () => setState(() => _sort = 'Newest'),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.push_pin, color: AppColors.primary, size: 20),
                    SizedBox(width: 6),
                    Text('Pinned Notebook',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                Text('${pinned.length}',
                    style: const TextStyle(color: AppColors.textMuted)),
              ],
            ),
            const SizedBox(height: 8),
            if (pinned.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Center(
                    child: Column(
                      children: const [
                        Icon(Icons.push_pin_outlined, size: 40, color: AppColors.textMuted),
                        SizedBox(height: 8),
                        Text('No pinned notes yet.',
                            style: TextStyle(color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...pinned.map((note) => _buildNoteCard(context, note)),
            const SizedBox(height: 20),
            const Text('Recent Notes',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            if (visible.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.note_alt_outlined,
                            size: 48, color: AppColors.textMuted),
                        const SizedBox(height: 10),
                        Text(_searchText.isNotEmpty
                            ? 'No notes match your search.'
                            : 'No notes found.'),
                      ],
                    ),
                  ),
                ),
              )
            else
              ...visible.take(5).map((note) => _buildRecentItem(context, note)),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildMetric(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildNoteCard(BuildContext context, Note note) {
    return Card(
      child: InkWell(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ViewNoteScreen(note: note)),
          );
          await _loadData();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      note.title.isEmpty ? 'Untitled Note' : note.title,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const Icon(Icons.bookmark, color: AppColors.primary),
                ],
              ),
              const SizedBox(height: 8),
              Text(note.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecentItem(BuildContext context, Note note) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ViewNoteScreen(note: note)),
          );
          await _loadData();
        },
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: note.accentColor.withOpacity(.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(Icons.description_outlined, color: note.accentColor, size: 20),
        ),
        title: Text(note.title.isEmpty ? 'Untitled Note' : note.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text(note.content,
            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
        trailing: Text(note.category,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
      ),
    );
  }
}
