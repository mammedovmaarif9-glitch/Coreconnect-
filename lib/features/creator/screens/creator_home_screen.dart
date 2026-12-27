import 'package:flutter/material.dart';

import 'creator_users_screen.dart';
import 'creator_announcements_screen.dart';

class CreatorHomeScreen extends StatelessWidget {
  const CreatorHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Creator Paneli'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.people_outline,
                color: Colors.blue,
              ),
              title: const Text('İstifadəçilər'),
              subtitle: const Text('Qeydiyyatdan keçmiş istifadəçilər'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CreatorUsersScreen(),
                  ),
                );
              },
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.campaign_outlined,
                color: Colors.blue,
              ),
              title: const Text('Elan göndər'),
              subtitle: const Text('Bütün istifadəçilərə elan hazırla'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const CreatorAnnouncementsScreen(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
