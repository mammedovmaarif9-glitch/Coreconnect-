import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class CreatorUsersScreen extends StatelessWidget {
  const CreatorUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('İstifadəçilər')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('publicProfiles')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('İstifadəçiləri yükləmək mümkün olmadı.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final users = snapshot.data?.docs ?? [];

          if (users.isEmpty) {
            return const Center(child: Text('Hələ istifadəçi yoxdur.'));
          }

          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final data = users[index].data();
              final username =
                  data['username']?.toString() ?? 'İstifadəçi';
              final publicId = data['publicId']?.toString() ?? '';
              final photoUrl = data['photoUrl']?.toString() ?? '';

              return ListTile(
                leading: CircleAvatar(
                  backgroundImage:
                      photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                  child: photoUrl.isEmpty ? const Icon(Icons.person) : null,
                ),
                title: Text(username),
                subtitle: Text(publicId),
              );
            },
          );
        },
      ),
    );
  }
}
