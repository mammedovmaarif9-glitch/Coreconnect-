import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/theme/app_background.dart';
import '../../models/chat_message.dart';
import '../../widgets/message_bubble.dart';
import '../../widgets/message_input.dart';
import '../group_service.dart';

class GroupConversationScreen extends StatefulWidget {
  final String groupId;
  final String groupName;

  const GroupConversationScreen({
    super.key,
    required this.groupId,
    required this.groupName,
  });

  @override
  State<GroupConversationScreen> createState() =>
      _GroupConversationScreenState();
}

class _GroupConversationScreenState extends State<GroupConversationScreen> {
  bool _sending = false;

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF20243B),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: error
                ? Colors.redAccent.withValues(alpha: 0.4)
                : const Color(0xFF9B72F5).withValues(alpha: 0.4),
          ),
        ),
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline : Icons.check_circle_outline,
              color: error ? Colors.redAccent : const Color(0xFFB69CFF),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteGroup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF171B30),
        title: const Text(
          'Qrupu sil?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Qrup və onun mesajları silinəcək. Bu əməliyyat geri qaytarılmır.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Xeyr'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Bəli, sil'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await GroupService.instance.deleteGroup(groupId: widget.groupId);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        _showMessage(
          e.toString().replaceFirst('Exception: ', ''),
          error: true,
        );
      }
    }
  }

  Future<void> _renameGroup() async {
    final controller = TextEditingController();

    try {
      final group = await FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .get();

      if (!mounted) return;

      if (!group.exists) {
        throw Exception('Qrup tapılmadı.');
      }

      if (group.data()?['createdBy'] != GroupService.instance.currentUid) {
        throw Exception('Yalnız qrup yaradıcısı adı dəyişə bilər.');
      }

      controller.text = group.data()?['name']?.toString() ?? widget.groupName;

      final newName = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: const Color(0xFF171B30),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            title: const Text(
              'Qrupun adını dəyiş',
              style: TextStyle(color: Colors.white),
            ),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLength: 60,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Yeni qrup adı',
                labelStyle: const TextStyle(color: Colors.white70),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Ləğv et'),
              ),
              FilledButton(
                onPressed: () {
                  final value = controller.text.trim();
                  if (value.isEmpty) return;
                  Navigator.pop(dialogContext, value);
                },
                child: const Text('Yadda saxla'),
              ),
            ],
          );
        },
      );

      if (!mounted || newName == null) return;

      await GroupService.instance.renameGroup(
        groupId: widget.groupId,
        name: newName,
      );

      if (!mounted) return;
      _showMessage('Qrupun adı dəyişdirildi.');
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        error: true,
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _showMembers() async {
    try {
      final group = await FirebaseFirestore.instance
          .collection('groups')
          .doc(widget.groupId)
          .get();

      if (!group.exists) throw Exception('Qrup tapılmadı.');

      final groupData = group.data() ?? {};
      final members = List<String>.from(groupData['members'] ?? []);
      final creatorUid = groupData['createdBy']?.toString() ?? '';
      final admins = List<String>.from(groupData['admins'] ?? [creatorUid]);

      final profiles = await Future.wait(
        members.map((uid) async {
          final profile = await FirebaseFirestore.instance
              .collection('publicProfiles')
              .doc(uid)
              .get();
          final data = profile.data() ?? {};
          return {
            'uid': uid,
            'username': data['username']?.toString() ?? 'İstifadəçi',
            'photoUrl': data['photoUrl']?.toString() ?? '',
            'isAdmin': admins.contains(uid),
            'isCreator': uid == creatorUid,
          };
        }),
      );

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF151A2E),
        showDragHandle: true,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        builder: (sheetContext) {
          final currentUid = GroupService.instance.currentUid;
          final isCreator = currentUid == creatorUid;
          final isAdmin = admins.contains(currentUid);

          return SafeArea(
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.60,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        const Icon(Icons.groups_rounded,
                            color: Color(0xFFB69CFF), size: 25),
                        const SizedBox(width: 10),
                        Text(
                          'Qrup üzvləri',
                          style: Theme.of(sheetContext)
                              .textTheme
                              .titleLarge
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const Spacer(),
                        if (isAdmin)
                          IconButton(
                            tooltip: 'Üzv əlavə et',
                            onPressed: () {
                              Navigator.pop(sheetContext);
                              _addGroupMember();
                            },
                            icon: const Icon(Icons.person_add_alt_1_rounded,
                                color: Color(0xFFB69CFF)),
                          ),
                        Text(
                          '${profiles.length}',
                          style: const TextStyle(
                            color: Color(0xFFB69CFF),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(color: Colors.white12, height: 1),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: profiles.length,
                      itemBuilder: (context, index) {
                        final member = profiles[index];
                        final memberUid = member['uid'] as String;
                        final photoUrl = member['photoUrl'] as String;
                        final targetIsCreator = member['isCreator'] == true;
                        final targetIsAdmin = member['isAdmin'] == true;
                        final isSelf = memberUid == currentUid;

                        final canManage = !isSelf &&
                            !targetIsCreator &&
                            isAdmin &&
                            (isCreator || !targetIsAdmin);

                        return Container(
                          margin: const EdgeInsets.only(bottom: 9),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.045),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.06),
                            ),
                          ),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: const Color(0xFF292044),
                              backgroundImage: photoUrl.isNotEmpty
                                  ? NetworkImage(photoUrl)
                                  : null,
                              child: photoUrl.isEmpty
                                  ? const Icon(Icons.person,
                                      color: Color(0xFFB69CFF))
                                  : null,
                            ),
                            title: Text(
                              member['username'] as String,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              targetIsCreator
                                  ? 'Qrup yaradıcısı · Əsas admin'
                                  : targetIsAdmin
                                      ? (isSelf ? 'Sən · Admin' : 'Admin')
                                      : (isSelf ? 'Sən' : 'Qrup üzvü'),
                              style: const TextStyle(color: Colors.white54),
                            ),
                            trailing: canManage
                                ? PopupMenuButton<String>(
                                    icon: const Icon(Icons.more_vert,
                                        color: Colors.white70),
                                    onSelected: (action) async {
                                      try {
                                        if (action == 'promote' ||
                                            action == 'demote') {
                                          await GroupService.instance
                                              .setGroupAdmin(
                                            groupId: widget.groupId,
                                            memberUid: memberUid,
                                            makeAdmin: action == 'promote',
                                          );
                                          if (mounted) {
                                            _showMessage(action == 'promote'
                                                ? 'Admin təyin edildi.'
                                                : 'Adminlik ləğv edildi.');
                                          }
                                        } else if (action == 'remove') {
                                          await GroupService.instance
                                              .removeGroupMember(
                                            groupId: widget.groupId,
                                            memberUid: memberUid,
                                          );
                                          if (mounted) {
                                            _showMessage(
                                                'Üzv qrupdan çıxarıldı.');
                                          }
                                        }
                                      } catch (e) {
                                        if (mounted) {
                                          _showMessage(
                                            e.toString().replaceFirst(
                                                'Exception: ', ''),
                                            error: true,
                                          );
                                        }
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      if (isCreator && !targetIsAdmin)
                                        const PopupMenuItem(
                                          value: 'promote',
                                          child: Text('Admin təyin et'),
                                        ),
                                      if (isCreator && targetIsAdmin)
                                        const PopupMenuItem(
                                          value: 'demote',
                                          child: Text('Adminlikdən çıxar'),
                                        ),
                                      const PopupMenuItem(
                                        value: 'remove',
                                        child: Text('Qrupdan çıxar'),
                                      ),
                                    ],
                                  )
                                : (targetIsAdmin
                                    ? const Icon(Icons.shield_rounded,
                                        color: Color(0xFFB69CFF))
                                    : null),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        'Üzvləri yükləmək mümkün olmadı: $e',
        error: true,
      );
    }
  }

  Future<void> _addGroupMember() async {
    final controller = TextEditingController();
    final uid = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF151A2E),
        title:
            const Text('Üzv əlavə et', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: 'İstifadəçi UID-si',
            labelStyle: TextStyle(color: Colors.white70),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Ləğv et'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Əlavə et'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (uid == null || uid.trim().isEmpty || !mounted) return;
    try {
      await GroupService.instance.addGroupMember(
        groupId: widget.groupId,
        memberUid: uid,
      );
      if (mounted) _showMessage('Üzv qrupa əlavə edildi.');
    } catch (e) {
      if (mounted) {
        _showMessage(e.toString().replaceFirst('Exception: ', ''), error: true);
      }
    }
  }

  Future<void> _sendAudioMessage(String audioData) async {
    try {
      await GroupService.instance.sendAudioMessage(
        groupId: widget.groupId,
        audioData: audioData,
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage(e.toString().replaceFirst('Exception: ', ''), error: true);
    }
  }

  Future<void> _sendMessage(String text) async {
    if (_sending || text.trim().isEmpty) return;

    setState(() => _sending = true);

    try {
      await GroupService.instance.sendMessage(
        groupId: widget.groupId,
        text: text,
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.12),
        elevation: 0,
        titleSpacing: 0,
        title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('groups')
              .doc(widget.groupId)
              .snapshots(),
          builder: (context, snapshot) {
            final name =
                snapshot.data?.data()?['name']?.toString() ?? widget.groupName;

            return Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF9B72F5),
                        Color(0xFF3B70B8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF8B5CF6).withValues(alpha: 0.25),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Qrup söhbəti',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('groups')
                .doc(widget.groupId)
                .snapshots(),
            builder: (context, snapshot) {
              final groupData = snapshot.data?.data();
              final isCreator =
                  groupData?['createdBy'] == GroupService.instance.currentUid;

              if (!isCreator) return const SizedBox.shrink();

              return IconButton(
                tooltip: 'Qrupun adını dəyiş',
                onPressed: _renameGroup,
                icon: const Icon(
                  Icons.edit_rounded,
                  color: Color(0xFFB69CFF),
                ),
              );
            },
          ),
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('groups')
                .doc(widget.groupId)
                .snapshots(),
            builder: (context, snapshot) {
              final isCreator = snapshot.data?.data()?['createdBy'] ==
                  GroupService.instance.currentUid;
              if (!isCreator) return const SizedBox.shrink();

              return IconButton(
                tooltip: 'Qrupu sil',
                onPressed: _deleteGroup,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.redAccent,
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Qrup üzvləri',
            onPressed: _showMembers,
            icon: const Icon(
              Icons.people_alt_rounded,
              color: Colors.white70,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: AppBackground(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: GroupService.instance.watchMessages(
                  widget.groupId,
                ),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Mesajları yükləmək mümkün olmadı.',
                        style: TextStyle(color: Colors.white70),
                      ),
                    );
                  }

                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: Color(0xFFB69CFF),
                      ),
                    );
                  }

                  final documents = snapshot.data ?? [];

                  if (documents.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 86,
                            height: 86,
                            decoration: BoxDecoration(
                              color: const Color(0xFF8B5CF6)
                                  .withValues(alpha: 0.13),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFFB69CFF)
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Icon(
                              Icons.forum_rounded,
                              size: 38,
                              color: Color(0xFFB69CFF),
                            ),
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Söhbətə başla',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 7),
                          const Text(
                            'Qrupda ilk mesajı sən yaz.',
                            style: TextStyle(
                              color: Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  final currentUid = GroupService.instance.currentUid;

                  final messages = documents
                      .where((data) {
                        final hidden = List<String>.from(
                          data['deletedFor'] ?? const [],
                        );
                        return !hidden.contains(currentUid);
                      })
                      .map((data) => ChatMessage.fromFirestore(
                            data['id']?.toString() ?? '',
                            data,
                            currentUid,
                          ))
                      .toList();

                  messages.sort((a, b) {
                    if (a.isPinned != b.isPinned) {
                      return a.isPinned ? -1 : 1;
                    }
                    return a.createdAt.compareTo(b.createdAt);
                  });

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 14,
                    ),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final message = messages[index];

                      return MessageBubble(
                        message: message,
                        onDelete: message.isMine
                            ? () async {
                                try {
                                  await GroupService.instance
                                      .deleteGroupMessage(
                                    groupId: widget.groupId,
                                    messageId: message.id,
                                  );
                                } catch (e) {
                                  if (!mounted) return;
                                  _showMessage(
                                    e.toString(),
                                    error: true,
                                  );
                                }
                              }
                            : null,
                        onDeleteForMe: () async {
                          try {
                            await GroupService.instance.deleteGroupMessageForMe(
                              groupId: widget.groupId,
                              messageId: message.id,
                            );
                          } catch (e) {
                            if (!mounted) return;
                            _showMessage(
                              e.toString(),
                              error: true,
                            );
                          }
                        },
                        onPin: () async {
                          try {
                            await GroupService.instance.pinGroupMessage(
                              groupId: widget.groupId,
                              messageId: message.id,
                            );
                          } catch (e) {
                            if (!mounted) return;
                            _showMessage(e.toString(), error: true);
                          }
                        },
                        onReply: () {
                          _showMessage('Cavab: ${message.text}');
                        },
                      );
                    },
                  );
                },
              ),
            ),
            MessageInput(
              onSend: _sendMessage,
              onAudioReady: _sendAudioMessage,
              onImageSelected: (_) {
                _showMessage(
                  'Qrupda şəkil göndərilməsi hələ qoşulmayıb.',
                );
              },
              onVideoSelected: (_) {
                _showMessage(
                  'Qrupda video göndərilməsi hələ qoşulmayıb.',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
