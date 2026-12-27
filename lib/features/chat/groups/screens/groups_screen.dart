import 'package:flutter/material.dart';

import '../group_service.dart';
import 'create_group_screen.dart';
import 'group_conversation_screen.dart';

class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qruplar'),
        actions: [
          IconButton(
            tooltip: 'Qrup yarat',
            icon: const Icon(Icons.group_add),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CreateGroupScreen(),
                ),
              );
            },
          ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: GroupService.instance.watchGroups(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Text('Qrupları yükləmək mümkün olmadı.'),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final groups = snapshot.data ?? [];

          if (groups.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.groups_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 12),
                  const Text('Hələ qrup yoxdur.'),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CreateGroupScreen(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('İlk qrupunu yarat'),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            itemCount: groups.length,
            itemBuilder: (context, index) {
              final group = groups[index];
              final groupId = group['groupId']?.toString() ?? '';
              final name = group['name']?.toString() ?? 'Qrup';
              final lastMessage =
                  group['lastMessage']?.toString() ?? '';
              final members = group['members'] is List
                  ? (group['members'] as List).length
                  : 0;

              return ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.groups),
                ),
                title: Text(name),
                subtitle: Text(
                  lastMessage.isEmpty
                      ? '$members üzv'
                      : lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: groupId.isEmpty
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => GroupConversationScreen(
                              groupId: groupId,
                              groupName: name,
                            ),
                          ),
                        );
                      },
              );
            },
          );
        },
      ),
    );
  }
}
