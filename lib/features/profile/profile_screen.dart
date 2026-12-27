import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/theme/app_theme.dart';
import '../../services/profile_service.dart';
import '../creator/screens/creator_users_screen.dart';

class ProfileScreen extends StatefulWidget {
  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;

  const ProfileScreen({
    super.key,
    this.currentLanguage = 'az',
    this.onLanguageChanged = _defaultLanguageChanged,
  });

  static void _defaultLanguageChanged(String value) {}

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const String creatorUid = 'WgsxOIvoXdXXFSNbjiwakxhVlHK2';

  final ProfileService _profileService = ProfileService.instance;

  Map<String, dynamic>? _profile;
  String? _publicId;
  bool _loading = true;

  bool get _isCreator {
    final user = FirebaseAuth.instance.currentUser;
    return user?.uid == creatorUid &&
        user?.email?.trim().toLowerCase() == 'mammedovmaarif9@gmail.com';
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      await _profileService.ensureProfile();

      final profile = await _profileService.getMyProfile();
      final publicId = await _profileService.getMyPublicId();

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _publicId = publicId;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Profil yüklənmədi: $e')),
      );
    }
  }

  Future<void> _copyId() async {
    if (_publicId == null) return;

    await Clipboard.setData(
      ClipboardData(text: _publicId!),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Core Connect ID kopyalandı!'),
      ),
    );
  }

  Future<void> _editProfile() async {
    final controller = TextEditingController(
      text: _profile?['username']?.toString() ?? '',
    );

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Profili redaktə et'),
          content: TextField(
            controller: controller,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Ad',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Ləğv et'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  controller.text.trim(),
                );
              },
              child: const Text('Yadda saxla'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newName == null || newName.trim().isEmpty) return;

    try {
      await _profileService.updateProfile(username: newName);

      if (!mounted) return;

      setState(() {
        _profile = {
          ...?_profile,
          'username': newName.trim(),
        };
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil yeniləndi!')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Xəta: $e')),
      );
    }
  }

  Widget _creatorBadge() {
    return const Chip(
      avatar: Icon(
        Icons.verified,
        color: Colors.white,
        size: 18,
      ),
      label: Text(
        'CREATOR',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: AppTheme.primary,
    );
  }

  @override
  Widget build(BuildContext context) {
    final username = _profile?['username']?.toString() ?? 'İstifadəçi';

    final photoUrl = _profile?['photoUrl']?.toString();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadProfile,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const SizedBox(height: 20),
                  Center(
                    child: CircleAvatar(
                      radius: 48,
                      backgroundColor: const Color(0xFFE0EAFF),
                      backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                          ? NetworkImage(photoUrl)
                          : null,
                      child: photoUrl == null || photoUrl.isEmpty
                          ? const Icon(
                              Icons.person,
                              size: 55,
                              color: AppTheme.primary,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    username,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (_isCreator) ...[
                    const SizedBox(height: 8),
                    Center(child: _creatorBadge()),
                  ],
                  const SizedBox(height: 20),
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.fingerprint,
                        color: AppTheme.primary,
                      ),
                      title: const Text('Core Connect ID'),
                      subtitle: SelectableText(
                        _publicId ?? 'ID tapılmadı',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.copy),
                        onPressed: _publicId == null ? null : _copyId,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  _profileOption(
                    icon: Icons.edit_outlined,
                    title: 'Profili redaktə et',
                    onTap: _editProfile,
                  ),
                  if (_isCreator)
                    _profileOption(
                      icon: Icons.verified_user_outlined,
                      title: 'Creator hesabı',
                      onTap: _showCreatorSettings,
                    ),
                  _profileOption(
                    icon: Icons.lock_outline,
                    title: 'Məxfilik və təhlükəsizlik',
                    onTap: () => _showMessage(context),
                  ),
                  _profileOption(
                    icon: Icons.notifications_outlined,
                    title: 'Bildirişlər',
                    onTap: () => _showMessage(context),
                  ),
                  _profileOption(
                    icon: Icons.palette_outlined,
                    title: 'Görünüş',
                    onTap: () => _showMessage(context),
                  ),
                  ListTile(
                    leading: const Icon(
                      Icons.language,
                      color: AppTheme.primary,
                    ),
                    title: const Text('Dil'),
                    trailing: DropdownButton<String>(
                      value: widget.currentLanguage,
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(
                          value: 'az',
                          child: Text('AZ'),
                        ),
                        DropdownMenuItem(
                          value: 'en',
                          child: Text('EN'),
                        ),
                        DropdownMenuItem(
                          value: 'tr',
                          child: Text('TR'),
                        ),
                        DropdownMenuItem(
                          value: 'ru',
                          child: Text('RU'),
                        ),
                        DropdownMenuItem(
                          value: 'es',
                          child: Text('ES'),
                        ),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          widget.onLanguageChanged(value);
                        }
                      },
                    ),
                  ),
                  _profileOption(
                    icon: Icons.info_outline,
                    title: 'Haqqımızda',
                    onTap: () {
                      showAboutDialog(
                        context: context,
                        applicationName: 'Core Connect',
                        applicationVersion: '1.1.4',
                        children: [
                          const SizedBox(height: 16),
                          const Text('Yaradan: Məmmədov Maarif'),
                          if (_isCreator) ...[
                            const SizedBox(height: 8),
                            _creatorBadge(),
                          ],
                          const SizedBox(height: 8),
                          const Text('Köməkçi: ChatGPT'),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Widget _profileOption({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.primary),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }


  void _showCreatorSettings() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CreatorUsersScreen(),
      ),
    );
  }

  void _showMessage(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Bu funksiya sonrakı mərhələdə qoşulacaq.',
        ),
      ),
    );
  }
}
