import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CreatorAnnouncementsScreen extends StatefulWidget {
  const CreatorAnnouncementsScreen({super.key});

  @override
  State<CreatorAnnouncementsScreen> createState() =>
      _CreatorAnnouncementsScreenState();
}

class _CreatorAnnouncementsScreenState
    extends State<CreatorAnnouncementsScreen> {
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  bool _sending = false;

  static const String creatorUid =
      'WgsxOIvoXdXXFSNbjiwakxhVlHK2';

  Future<void> _sendAnnouncement() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null || user.uid != creatorUid) {
      return;
    }

    final title = _titleController.text.trim();
    final message = _messageController.text.trim();

    if (title.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Başlıq və elan mətni boş ola bilməz.')),
      );
      return;
    }

    setState(() => _sending = true);

    try {
      await FirebaseFirestore.instance
          .collection('announcements')
          .add({
        'title': title,
        'message': message,
        'creatorUid': creatorUid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      _titleController.clear();
      _messageController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Elan uğurla göndərildi.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Elanı göndərmək mümkün olmadı.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Elan göndər')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Elanın başlığı',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _messageController,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Elanın mətni',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _sending ? null : _sendAnnouncement,
            icon: const Icon(Icons.send),
            label: Text(_sending ? 'Göndərilir...' : 'Bütün istifadəçilərə göndər'),
          ),
          const SizedBox(height: 12),
          const Text(
            'Elan Firestore bazasında saxlanılacaq. İstifadəçilərə bildiriş '
            'çatdırılması ayrıca mərhələdə qoşulacaq.',
          ),
        ],
      ),
    );
  }
}
