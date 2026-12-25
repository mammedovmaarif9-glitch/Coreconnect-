
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../services/chat_service.dart';
import '../../calls/screens/calls_screen.dart';
import '../../profile/profile_screen.dart';
import 'contacts_screen.dart';
import 'conversation_screen.dart';

class ChatListScreen extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;

  const ChatListScreen({
    super.key,
    required this.currentLanguage,
    required this.onLanguageChanged,
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final TextEditingController searchController =
      TextEditingController();

  final ChatService chatService = ChatService.instance;

  late List<Map<String, dynamic>> chats;

  @override
  void initState() {
    super.initState();

    chats = [
      {
        'name': 'Alex Morgan',
        'message': 'Salam! Necəsən?',
        'time': '12:45',
        'avatar': 'A',
        'online': true,
      },
      {
        'name': 'Emma Wilson',
        'message': 'Şəkil göndərdi',
        'time': '11:30',
        'avatar': 'E',
        'online': true,
      },
      {
        'name': 'Core Friends',
        'message': 'Daniel: Gəlirsiniz?',
        'time': '10:15',
        'avatar': 'C',
        'online': false,
      },
      {
        'name': 'Michael Brown',
        'message': 'Görüşərik!',
        'time': 'Dünən',
        'avatar': 'M',
        'online': false,
      },
    ];
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void openConversation(String name) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ConversationScreen(
          contactName: name,
        ),
      ),
    );
  }

  Future<void> createNewChat() async {
    final controller = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final t = AppLocalizations(widget.currentLanguage);

        return AlertDialog(
          title: Text(t.get('newChat')),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: t.get('enterName'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(t.get('cancel')),
            ),
            FilledButton(
              onPressed: () {
                final value = controller.text.trim();

                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(t.get('create')),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (!mounted || name == null || name.trim().isEmpty) {
      return;
    }

    setState(() {
      chats.insert(0, {
        'name': name,
        'message': '',
        'time': 'İndi',
        'avatar': name[0].toUpperCase(),
        'online': false,
      });
    });

    openConversation(name);
  }

  void openSection(int index) {
    Widget page;

    switch (index) {
      case 1:
        page = const CallsScreen();
        break;
      case 2:
        page = const ContactsScreen();
        break;
      case 3:
        page = ProfileScreen(
          currentLanguage: widget.currentLanguage,
          onLanguageChanged: widget.onLanguageChanged,
        );
        break;
      default:
        return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations(widget.currentLanguage);

    final filteredChats = chats.where((chat) {
      return chat['name']
          .toString()
          .toLowerCase()
          .contains(searchController.text.toLowerCase());
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          t.get('appName'),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: t.get('language'),
            icon: const Icon(Icons.language),
            onSelected: widget.onLanguageChanged,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'az',
                child: Text('Azərbaycan'),
              ),
              PopupMenuItem(
                value: 'en',
                child: Text('English'),
              ),
              PopupMenuItem(
                value: 'tr',
                child: Text('Türkçe'),
              ),
              PopupMenuItem(
                value: 'ru',
                child: Text('Русский'),
              ),
              PopupMenuItem(
                value: 'es',
                child: Text('Español'),
              ),
            ],
          ),
          IconButton(
            onPressed: createNewChat,
            icon: const Icon(Icons.edit_square),
            tooltip: t.get('newChat'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: t.get('search'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          Expanded(
            child: filteredChats.isEmpty
                ? Center(
                    child: Text(t.get('empty')),
                  )
                : ListView.separated(
                    itemCount: filteredChats.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      indent: 82,
                    ),
                    itemBuilder: (context, index) {
                      final chat = filteredChats[index];

                      return ListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 7,
                        ),
                        leading: Stack(
                          children: [
                            CircleAvatar(
                              radius: 27,
                              backgroundColor:
                                  AppTheme.primary.withAlpha(25),
                              child: Text(
                                chat['avatar'],
                                style: const TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                ),
                              ),
                            ),
                            if (chat['online'])
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 13,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        title: Text(
                          chat['name'],
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          chat['message'],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: Text(chat['time']),
                        onTap: () =>
                            openConversation(chat['name']),
                      );
                    },
                  ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            selectedIcon: const Icon(Icons.chat_bubble),
            label: t.get('chats'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.call_outlined),
            label: t.get('calls'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.people_outline),
            label: t.get('contacts'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: t.get('profile'),
          ),
        ],
        onDestinationSelected: openSection,
      ),
    );
  }
}
