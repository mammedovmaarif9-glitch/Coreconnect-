import 'package:flutter/material.dart';

import '../../../services/chat_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/theme/app_background.dart';
import '../../announcements_screen.dart';
import '../../calls/screens/calls_screen.dart';
import '../../profile/profile_screen.dart';
import '../groups/screens/groups_screen.dart';
import 'contacts_screen.dart';
import 'conversation_screen.dart';

class ChatListScreen extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;

  const ChatListScreen({
    super.key,
    this.currentLanguage = 'az',
    this.onLanguageChanged = _defaultLanguageChanged,
  });

  static void _defaultLanguageChanged(String value) {}

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  AppLocalizations get l => AppLocalizations.of(context);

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
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (context, animation, secondaryAnimation) => page,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.06, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }

  Widget _glassCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.065),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.09),
        ),
      ),
      child: child,
    );
  }

  Widget _searchBox() {
    return _glassCard(
      child: TextField(
        controller: searchController,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: l.get('search'),
          hintStyle: const TextStyle(color: Colors.white54),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: Color(0xFFB69CFF),
          ),
          suffixIcon: searchQuery.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    searchController.clear();
                    setState(() => searchQuery = '');
                  },
                  icon: const Icon(Icons.close, color: Colors.white70),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 17),
        ),
        onChanged: (value) {
          setState(() => searchQuery = value.toLowerCase().trim());
        },
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: const Color(0x338B5CF6),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Icon(
              icon,
              size: 38,
              color: const Color(0xFFB69CFF),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _chatTile(Map<String, dynamic> chat) {
    final contactUid = chat['uid']?.toString() ?? '';
    final contactName = chat['username']?.toString() ?? 'İstifadəçi';
    final lastMessage = chat['lastMessage']?.toString() ?? '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: _glassCard(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 7,
          ),
          leading: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF9B72F5),
                  Color(0xFF3B70B8),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8B5CF6).withValues(alpha: 0.25),
                  blurRadius: 12,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 26,
              backgroundColor: const Color(0xFF6245A8),
              backgroundImage: (chat['photoUrl'] != null &&
                      chat['photoUrl'].toString().isNotEmpty)
                  ? NetworkImage(chat['photoUrl'].toString())
                  : null,
              child: (chat['photoUrl'] == null ||
                      chat['photoUrl'].toString().isEmpty)
                  ? Text(
                      contactName.isNotEmpty
                          ? contactName[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  : null,
            ),
          ),
          title: Text(
            contactName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              lastMessage.isEmpty ? 'Söhbətə başla' : lastMessage,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 12,
              ),
            ),
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 15,
            color: Colors.white38,
          ),
          onTap: () {
            _openPage(
              ConversationScreen(
                contactUid: contactUid,
                contactName: contactName,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _chatList() {
    return StreamBuilder<List<Map<String, dynamic>>>(
      stream: chatService.watchChatList(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('CHAT LIST FIREBASE ERROR: ${snapshot.error}');
          return _emptyState(
            icon: Icons.cloud_off_rounded,
            title: l.get('loadError'),
            subtitle: snapshot.error.toString(),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(
              color: Color(0xFFB69CFF),
            ),
          );
        }

        final chats = snapshot.data ?? [];

        final filteredChats = chats.where((chat) {
          final name = (chat['username'] ?? '').toString().toLowerCase();
          return name.contains(searchQuery);
        }).toList();

        if (filteredChats.isEmpty) {
          return _emptyState(
            icon: searchQuery.isNotEmpty
                ? Icons.search_off_rounded
                : Icons.forum_outlined,
            title: searchQuery.isNotEmpty
                ? 'Nəticə tapılmadı'
                : l.get('empty'),
            subtitle: searchQuery.isNotEmpty
                ? 'Başqa adla axtarış edin.'
                : 'Kontaktlarınızdan birini seçərək söhbətə başlayın.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          itemCount: filteredChats.length,
          itemBuilder: (context, index) {
            return _chatTile(filteredChats[index]);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 20,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Core Connect',
              style: TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
            Text(
              'Söhbətləriniz',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l.get('groups'),
            icon: const Icon(
              Icons.groups_rounded,
              color: Color(0xFFB69CFF),
            ),
            onPressed: () => _openPage(const GroupsScreen()),
          ),
          IconButton(
            tooltip: l.get('addContact'),
            icon: const Icon(
              Icons.person_add_alt_1_rounded,
              color: Color(0xFFB69CFF),
            ),
            onPressed: () => _openPage(const ContactsScreen()),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: AppBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _searchBox(),
            ),
            Expanded(child: _chatList()),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xF2101426),
        indicatorColor: const Color(0x558B5CF6),
        selectedIndex: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: l.get('chats'),
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline_rounded),
            selectedIcon: Icon(Icons.people_rounded),
            label: l.get('contacts'),
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            selectedIcon: Icon(Icons.groups_rounded),
            label: l.get('groups'),
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign_rounded),
            label: l.get('announcements'),
          ),
          NavigationDestination(
            icon: Icon(Icons.call_outlined),
            selectedIcon: Icon(Icons.call_rounded),
            label: l.get('calls'),
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: l.get('profile'),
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
            _openPage(ProfileScreen(
              currentLanguage: widget.currentLanguage,
              onLanguageChanged: widget.onLanguageChanged,
            ));
          }
        },
      ),
    );
  }
}
