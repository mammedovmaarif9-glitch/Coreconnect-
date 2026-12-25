import 'package:flutter/material.dart';

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});

  static const List<Map<String, String>> contacts = [
    {'name': 'Alex Morgan', 'status': 'Onlayn'},
    {'name': 'Emma Wilson', 'status': 'Son görülmə: bu gün'},
    {'name': 'Michael Brown', 'status': 'Onlayn'},
    {'name': 'Sophia Davis', 'status': 'Son görülmə: dünən'},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kontaktlar'),
      ),
      body: ListView.builder(
        itemCount: contacts.length,
        itemBuilder: (context, index) {
          final contact = contacts[index];

          return ListTile(
            leading: CircleAvatar(
              child: Text(contact['name']![0]),
            ),
            title: Text(contact['name']!),
            subtitle: Text(contact['status']!),
            trailing: const Icon(Icons.chat_bubble_outline),
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '${contact['name']} seçildi',
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

