import 'package:flutter/material.dart';

import '../main.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'archive_and_trash_screens.dart';
import 'login_screen.dart';
import 'profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() =>
      _SettingsScreenState();
}

class _SettingsScreenState
    extends State<SettingsScreen> {
  Map<String, dynamic>? _user;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final user =
    await AuthService.currentUser();

    if (!mounted) return;

    setState(() {
      _user = user;
      _loading = false;
    });
  }

  Future<void> _logout() async {
    await AuthService.logout();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) =>
        const LoginScreen(),
      ),
          (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        Theme.of(context).brightness ==
            Brightness.dark;

    if (_loading) {
      return const Scaffold(
        body: Center(
          child:
          CircularProgressIndicator(),
        ),
      );
    }

    final name =
        _user?['name'] ?? 'User';

    final email =
        _user?['email'] ?? '';

    return Scaffold(
      appBar: AppBar(
        title:
        const Text("Settings"),
      ),

      body: ListView(
        padding:
        const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              contentPadding:
              const EdgeInsets.all(
                12,
              ),
              leading:
              const CircleAvatar(
                radius: 26,
                backgroundColor:
                AppColors
                    .primaryLight,
                child: Icon(
                  Icons.person,
                  color:
                  AppColors.primary,
                  size: 28,
                ),
              ),
              title: Text(
                name,
                style:
                const TextStyle(
                  fontWeight:
                  FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              subtitle: Text(
                email,
                style:
                const TextStyle(
                  fontSize: 12,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ProfileScreen(),
                  ),
                );
                await _loadUser();
              },
            ),
          ),

          const SizedBox(
              height: 16),

          const Text(
            "APPEARANCE",
            style:
            TextStyle(
              color:
              AppColors.primary,
              fontWeight:
              FontWeight.bold,
              fontSize: 11,
            ),
          ),

          const SizedBox(height: 8),

          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary:
                  const Icon(
                    Icons
                        .dark_mode_outlined,
                  ),
                  title:
                  const Text(
                    "Dark Mode",
                  ),
                  subtitle:
                  const Text(
                    "Match device theme or force dark",
                  ),
                  value: isDark,
                  onChanged:
                      (value) {
                    SmartNotesApp.of(
                      context,
                    ).toggleTheme(
                      value,
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(
              height: 16),

          const Text(
            "STORAGE & BACKUP",
            style:
            TextStyle(
              color:
              AppColors.primary,
              fontWeight:
              FontWeight.bold,
              fontSize: 11,
            ),
          ),

          const SizedBox(height: 8),

          Card(
            child: Column(
              children: [
                ListTile(
                  leading:
                  const Icon(
                    Icons
                        .archive_outlined,
                  ),
                  title:
                  const Text(
                    "Archive",
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                        const ArchiveScreen(),
                      ),
                    );
                  },
                ),

                const Divider(
                  height: 1,
                ),

                ListTile(
                  leading:
                  const Icon(
                    Icons
                        .delete_outline,
                    color:
                    AppColors.error,
                  ),
                  title:
                  const Text(
                    "Trash",
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                        const RecentlyDeletedScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(
              height: 24),

          SizedBox(
            width:
            double.infinity,
            child:
            OutlinedButton.icon(
              style:
              OutlinedButton
                  .styleFrom(
                foregroundColor:
                AppColors.error,
                padding:
                const EdgeInsets
                    .symmetric(
                  vertical: 14,
                ),
              ),
              icon:
              const Icon(
                Icons.logout,
              ),
              label:
              const Text(
                "Sign Out of Account",
              ),
              onPressed:
              _logout,
            ),
          ),

          const SizedBox(
              height: 24),
        ],
      ),
    );
  }
}