import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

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

class _GroupConversationScreenState
    extends State<GroupConversationScreen> {
  bool _sending = false;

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

      if (group.data()?['createdBy'] !=
          GroupService.instance.currentUid) {
        throw Exception('Yalnız qrup yaradıcısı adı dəyişə bilər.');
      }

      controller.text =
          group.data()?['name']?.toString() ?? widget.groupName;

      final newName = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Qrupun adını dəyiş'),
            content: TextField(
              controller: controller,
              autofocus: true,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Yeni qrup adı',
                border: OutlineInputBorder(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () =>
                    Navigator.pop(dialogContext),
                child: const Text('Ləğv et'),
              ),
              ElevatedButton(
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

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Qrupun adı dəyişdirildi.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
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

      if (!group.exists) {
        throw Exception('Qrup tapılmadı.');
      }

      final members =
          List<String>.from(group.data()?['members'] ?? []);

      final profiles = await Future.wait(
        members.map((uid) async {
          final profile = await FirebaseFirestore.instance
              .collection('publicProfiles')
              .doc(uid)
              .get();

          final data = profile.data() ?? {};

          return {
            'uid': uid,
            'username':
                data['username']?.toString() ?? 'İstifadəçi',
            'photoUrl':
                data['photoUrl']?.toString() ?? '',
          };
        }),
      );

      if (!mounted) return;

      showModalBottomSheet(
        context: context,
        showDragHandle: true,
        builder: (context) {
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Qrup üzvləri (${profiles.length})',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: profiles.length,
                    itemBuilder: (context, index) {
                      final member = profiles[index];
                      final photoUrl =
                          member['photoUrl'] as String;

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundImage: photoUrl.isNotEmpty
                              ? NetworkImage(photoUrl)
                              : null,
                          child: photoUrl.isEmpty
                              ? const Icon(Icons.person)
                              : null,
                        ),
                        title: Text(
                          member['username'] as String,
                        ),
                        subtitle: Text(
                          member['uid'] ==
                                  GroupService.instance.currentUid
                              ? 'Sən'
                              : 'Qrup üzvü',
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Üzvləri yükləmək mümkün olmadı: ${e.toString()}',
          ),
        ),
      );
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

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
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
      appBar: AppBar(
        title: Row(
          children: [
            const CircleAvatar(
              child: Icon(Icons.groups),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StreamBuilder<
                  DocumentSnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('groups')
                    .doc(widget.groupId)
                    .snapshots(),
                builder: (context, snapshot) {
                  final name = snapshot.data?.data()?['name']
                          ?.toString() ??
                      widget.groupName;

                  return Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  );
                },
              ),
            ),
          ],
        ),
        actions: [
          StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('groups')
                .doc(widget.groupId)
                .snapshots(),
            builder: (context, snapshot) {
              final groupData = snapshot.data?.data();

              final isCreator = groupData?['createdBy'] ==
                  GroupService.instance.currentUid;

              if (!isCreator) {
                return const SizedBox.shrink();
              }

              return IconButton(
                tooltip: 'Qrupun adını dəyiş',
                onPressed: _renameGroup,
                icon: const Icon(Icons.edit),
              );
            },
          ),
          IconButton(
            tooltip: 'Qrup üzvləri',
            onPressed: _showMembers,
            icon: const Icon(Icons.people),
          ),
        ],
      ),
      body: Column(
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
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final documents = snapshot.data ?? [];

                if (documents.isEmpty) {
                  return const Center(
                    child: Text('Qrupda ilk mesajı sən yaz.'),
                  );
                }

                final messages = documents.map((data) {
                  return ChatMessage.fromFirestore(
                    data['id']?.toString() ?? '',
                    data,
                    GroupService.instance.currentUid,
                  );
                }).toList();

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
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

                                ScaffoldMessenger.of(context)
                                    .showSnackBar(
                                  SnackBar(
                                    content: Text(e.toString()),
                                  ),
                                );
                              }
                            }
                          : null,
                      onReply: () {
                        ScaffoldMessenger.of(context)
                            .showSnackBar(
                          SnackBar(
                            content: Text(
                              'Cavab: ${message.text}',
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          MessageInput(
            onSend: _sendMessage,
            onImageSelected: (_) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Qrupda şəkil göndərilməsi hələ qoşulmayıb.',
                  ),
                ),
              );
            },
            onVideoSelected: (_) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Qrupda video göndərilməsi hələ qoşulmayıb.',
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
