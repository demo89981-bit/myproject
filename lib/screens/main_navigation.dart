
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'all_notes_screen.dart';
import 'categories_screen.dart';
import 'create_note_screen.dart';
import 'home_dashboard_screen.dart';
import 'settings_screen.dart';

class MainNavigationShell extends StatefulWidget {
  final int initialIndex;

  const MainNavigationShell({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationShell> createState() =>
      _MainNavigationShellState();
}

class _MainNavigationShellState
    extends State<MainNavigationShell> {
  late int _currentIndex;

  late List<Widget> _screens;

  final GlobalKey<HomeDashboardScreenState> _homeKey =
  GlobalKey<HomeDashboardScreenState>();

  final GlobalKey<CategoriesScreenState> _categoriesKey =
  GlobalKey<CategoriesScreenState>();

  @override
  void initState() {
    super.initState();

    _currentIndex = widget.initialIndex;
    _buildScreens();
  }

  void _buildScreens() {
    _screens = [
      HomeDashboardScreen(key: _homeKey),
      const AllNotesScreen(),
      CategoriesScreen(key: _categoriesKey),
      const SettingsScreen(),
    ];
  }

  Future<void> _createNote() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateNoteScreen(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _homeKey.currentState?.refresh();
      await _categoriesKey.currentState?.refresh();
    }
  }

  Future<void> _onTabSelected(int index) async {
    setState(() {
      _currentIndex = index;
    });

    if (index == 0) {
      await _homeKey.currentState?.refresh();
    } else if (index == 2) {
      await _categoriesKey.currentState?.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      floatingActionButton:
      (_currentIndex == 0 || _currentIndex == 1)
          ? FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text(
          'New Note',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        onPressed: _createNote,
      )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: _onTabSelected,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.description_outlined),
            selectedIcon: Icon(Icons.description),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            selectedIcon: Icon(Icons.folder),
            label: 'Categories',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
