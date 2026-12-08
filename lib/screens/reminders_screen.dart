import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> {
  bool _alert1 = true;
  bool _alert2 = true;
  bool _alert3 = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Reminders"),
        actions: [
          IconButton(icon: const Icon(Icons.add_alert), onPressed: () {}),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader("Today", "1 Due"),
          _buildReminderCard(
            title: "Submit Assignment",
            time: "5:00 PM (In 3 hours)",
            linkedNote: "Machine Learning Exam Prep",
            value: _alert1,
            onChanged: (val) => setState(() => _alert1 = val),
          ),
          const SizedBox(height: 16),

          _buildSectionHeader("Tomorrow", "Morning"),
          _buildReminderCard(
            title: "Project Meeting",
            time: "10:30 AM",
            linkedNote: "Flutter App Architecture",
            value: _alert2,
            onChanged: (val) => setState(() => _alert2 = val),
          ),
          const SizedBox(height: 16),

          _buildSectionHeader("Upcoming", "Scheduled"),
          _buildReminderCard(
            title: "Exam Preparation",
            time: "28 September • 9:00 AM",
            linkedNote: "Database Concepts Exam",
            value: _alert3,
            onChanged: (val) => setState(() => _alert3 = val),
          ),
          const SizedBox(height: 24),

          // Add / Set Reminder Form Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Set Reminder", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 4),
                  const Text("Never miss an assignment revision", style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  const SizedBox(height: 14),
                  const TextField(
                    decoration: InputDecoration(
                      labelText: "Reminder Title",
                      hintText: "Study Chapter 5",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(labelText: "Date", hintText: "Oct 25, 2024", prefixIcon: Icon(Icons.calendar_today, size: 18)),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(labelText: "Time", hintText: "4:00 PM", prefixIcon: Icon(Icons.access_time, size: 18)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                      onPressed: () {},
                      child: const Text("Save Reminder"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String badge) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(10)),
            child: Text(badge, style: const TextStyle(color: AppColors.primary, fontSize: 11, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard({
    required String title,
    required String time,
    required String linkedNote,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.notifications_active_outlined, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text(time, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ],
                  ),
                ),
                Switch(value: value, onChanged: onChanged, activeColor: AppColors.primary),
              ],
            ),
            const Divider(),
            Row(
              children: [
                const Icon(Icons.link, size: 16, color: AppColors.textMuted),
                const SizedBox(width: 6),
                Text(linkedNote, style: const TextStyle(fontSize: 12, color: AppColors.primary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}