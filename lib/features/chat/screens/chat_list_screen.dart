import 'package:flutter/material.dart';

import '../../../services/chat_service.dart';
import '../../announcements_screen.dart';
import '../../calls/screens/calls_screen.dart';
import '../../profile/profile_screen.dart';
import '../groups/screens/groups_screen.dart';
import 'contacts_screen.dart';
import 'conversation_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final ChatService chatService = ChatService.instance;
  final TextEditingController searchController = TextEditingController();

  String searchQuery = '';

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _openPage(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => page,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Core Connect'),
        actions: [
          IconButton(
            tooltip: 'Qruplar',
            icon: const Icon(Icons.groups),
            onPressed: () => _openPage(const GroupsScreen()),
          ),
          IconButton(
            tooltip: 'Kontakt əlavə et',
            icon: const Icon(Icons.person_add_alt_1),
            onPressed: () => _openPage(const ContactsScreen()),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Axtar...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onChanged: (value) {
                setState(() {
                  searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: chatService.watchChatList(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Söhbətləri yükləmək mümkün olmadı.'),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final chats = snapshot.data ?? [];

                final filteredChats = chats.where((chat) {
                  final name =
                      (chat['username'] ?? '').toString().toLowerCase();
                  return name.contains(searchQuery);
                }).toList();

                if (filteredChats.isEmpty) {
                  return const Center(
                    child: Text('Hələ söhbət yoxdur.'),
                  );
                }

                return ListView.builder(
                  itemCount: filteredChats.length,
                  itemBuilder: (context, index) {
                    final chat = filteredChats[index];
                    final contactUid = chat['uid']?.toString() ?? '';
                    final contactName =
                        chat['username']?.toString() ?? 'İstifadəçi';
                    final lastMessage =
                        chat['lastMessage']?.toString() ?? '';

                    return ListTile(
                      leading: CircleAvatar(
                        child: Text(
                          contactName.isNotEmpty
                              ? contactName[0].toUpperCase()
                              : '?',
                        ),
                      ),
                      title: Text(contactName),
                      subtitle: Text(
                        lastMessage.isEmpty ? 'Söhbətə başla' : lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        _openPage(
                          ConversationScreen(
                            contactUid: contactUid,
                            contactName: contactName,
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat),
            label: 'Söhbətlər',
          ),
          NavigationDestination(
            icon: Icon(Icons.people),
            label: 'Kontaktlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups),
            label: 'Qruplar',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            label: 'Elanlar',
          ),
          NavigationDestination(
            icon: Icon(Icons.call),
            label: 'Zənglər',
          ),
          NavigationDestination(
            icon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
        onDestinationSelected: (index) {
          if (index == 1) {
            _openPage(const ContactsScreen());
          } else if (index == 2) {
            _openPage(const GroupsScreen());
          } else if (index == 3) {
            _openPage(const AnnouncementsScreen());
          } else if (index == 4) {
            _openPage(const CallsScreen());
          } else if (index == 5) {
            _openPage(const ProfileScreen());
          }
        },
      ),
    );
  }
}
