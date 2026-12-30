import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_background.dart';
import '../../services/profile_service.dart';
import '../../services/auth_service.dart';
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
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  bool _photoUploading = false;

  Future<void> _changeProfilePhoto() async {
    if (_photoUploading) return;

    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (picked == null || !mounted) return;

      final sourceFile = File(picked.path);
      if (!await sourceFile.exists()) {
        throw Exception('Seçilmiş şəkil faylı tapılmadı.');
      }

      final cropped = await ImageCropper().cropImage(
        sourcePath: sourceFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Profil şəklini kəs',
            toolbarColor: const Color(0xFF151126),
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: const Color(0xFFB69CFF),
            cropStyle: CropStyle.circle,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Profil şəklini kəs',
            cropStyle: CropStyle.circle,
            aspectRatioLockEnabled: true,
          ),
        ],
      );

      if (cropped == null || !mounted) return;

      setState(() => _photoUploading = true);

      await _profileService.updateProfilePhoto(File(cropped.path));
      await _loadProfile();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil şəkli yeniləndi.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Şəkil yenilənmədi: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _photoUploading = false);
      }
    }
  }

  Future<void> _copyId() async {
    if (_publicId == null || _publicId!.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: _publicId!));
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ID kopyalandı')),
    );
  }

  Future<void> _editProfile() async {
    final controller = TextEditingController(
      text: (_profile?['username'] ??
              FirebaseAuth.instance.currentUser?.displayName ??
              '')
          .toString(),
    );

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Adı dəyiş'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(
            hintText: 'Yeni adınızı daxil edin',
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
            child: const Text('Yadda saxla'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (newName == null || newName.isEmpty) return;

    try {
      await _profileService.updateProfile(username: newName);
      await _loadProfile();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ad dəyişdirilə bilmədi')),
      );
    }
  }

  void _showAppearance() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF151A2E),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return ValueListenableBuilder<int>(
          valueListenable: AppTheme.backgroundIndex,
          builder: (context, selected, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Görünüş',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tətbiqin arxa fonunu seçin',
                    style: TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 20),
                  ...List.generate(
                    AppTheme.backgroundNames.length,
                    (index) => _backgroundOption(index, selected),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _backgroundOption(int index, int selected) {
    final colors = AppTheme.backgroundColors[index];
    final isSelected = selected == index;

    return GestureDetector(
      onTap: () => AppTheme.setBackground(index),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF9B7BFF)
                : Colors.white.withValues(alpha: 0.12),
            width: isSelected ? 2 : 1,
          ),
          color: Colors.white.withValues(alpha: 0.04),
        ),
        child: Row(
          children: [
            Container(
              width: 76,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                AppTheme.backgroundNames[index],
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle, color: Color(0xFFB69CFF)),
          ],
        ),
      ),
    );
  }

  Widget _creatorBadge() {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x338B5CF6),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x998B5CF6)),
      ),
      child: const Text(
        'CORE CONNECT CREATOR',
        style: TextStyle(
          color: Color(0xFFD7C7FF),
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _profileOption({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Color iconColor = const Color(0xFFB69CFF),
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.055),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 5,
        ),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: Colors.white54,
        ),
        onTap: onTap,
      ),
    );
  }

  void _showCreatorSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreatorUsersScreen(),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hesabdan çıxış'),
        content: const Text('Hesabınızdan çıxmaq istədiyinizə əminsiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Ləğv et'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Çıxış et'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await AuthService().logout();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Çıxış zamanı xəta: $e')),
      );
    }
  }

  void _showAbout() {
    showAboutDialog(
      context: context,
      applicationName: 'Core Connect',
      applicationVersion: '1.0.0',
      applicationLegalese: 'Müəllif: Maarif Məmmədov\n© 2026 Core Connect',
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final username =
        (_profile?['username'] ?? user?.displayName ?? 'İstifadəçi').toString();

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text(
          'Profil',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
      ),
      body: AppBackground(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFB69CFF)),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                children: [
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                    child: Column(
                      children: [
                        Stack(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFB69CFF),
                                    Color(0xFF42D9FF),
                                  ],
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF8B5CF6)
                                        .withValues(alpha: 0.35),
                                    blurRadius: 22,
                                  ),
                                ],
                              ),
                              child: CircleAvatar(
                                radius: 42,
                                backgroundColor: const Color(0xFF6245A8),
                                backgroundImage:
                                    (_profile?['photoUrl'] != null &&
                                            _profile!['photoUrl']
                                                .toString()
                                                .isNotEmpty)
                                        ? NetworkImage(
                                            _profile!['photoUrl'].toString(),
                                          )
                                        : null,
                                child: (_profile?['photoUrl'] == null ||
                                        _profile!['photoUrl']
                                            .toString()
                                            .isEmpty)
                                    ? Text(
                                        username.isNotEmpty
                                            ? username[0].toUpperCase()
                                            : 'U',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 30,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Material(
                                color: const Color(0xFF8B5CF6),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _photoUploading
                                      ? null
                                      : _changeProfilePhoto,
                                  child: Padding(
                                    padding: const EdgeInsets.all(9),
                                    child: _photoUploading
                                        ? const SizedBox(
                                            width: 17,
                                            height: 17,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.edit_rounded,
                                            color: Colors.white,
                                            size: 17,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          username,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (_isCreator) _creatorBadge(),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.fingerprint,
                                color: Color(0xFFB69CFF),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Core Connect ID: ${_publicId ?? '—'}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: _copyId,
                                icon: const Icon(
                                  Icons.copy_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 12),
                    child: Text(
                      'HESAB',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  _profileOption(
                    icon: Icons.edit_rounded,
                    title: 'Profili redaktə et',
                    subtitle: 'Adınızı dəyişin',
                    onTap: _editProfile,
                  ),
                  if (_isCreator)
                    _profileOption(
                      icon: Icons.admin_panel_settings_rounded,
                      title: 'Creator paneli',
                      subtitle: 'İstifadəçilərin idarə edilməsi',
                      onTap: _showCreatorSettings,
                      iconColor: const Color(0xFFFFC66D),
                    ),
                  _profileOption(
                    icon: Icons.logout_rounded,
                    title: 'Hesabdan çıxış',
                    subtitle: 'Core Connect hesabından çıxın',
                    onTap: _confirmLogout,
                    iconColor: const Color(0xFFFF7777),
                  ),
                  const SizedBox(height: 16),
                  const Padding(
                    padding: EdgeInsets.only(left: 4, bottom: 12),
                    child: Text(
                      'TƏTBİQ',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  _profileOption(
                    icon: Icons.palette_outlined,
                    title: 'Görünüş',
                    subtitle: 'Arxa fon və rəng mövzusu',
                    onTap: _showAppearance,
                  ),
                  _profileOption(
                    icon: Icons.language_rounded,
                    title: 'Dil',
                    subtitle: 'Tətbiqin dilini dəyişin',
                    onTap: () => _showLanguageDialog(),
                  ),
                  _profileOption(
                    icon: Icons.info_outline_rounded,
                    title: 'Haqqında',
                    subtitle: 'Core Connect haqqında məlumat',
                    onTap: _showAbout,
                  ),
                ],
              ),
      ),
    );
  }

  void _showLanguageDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Dil seçin'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _languageTile(dialogContext, 'az', 'Azərbaycan dili'),
            _languageTile(dialogContext, 'en', 'English'),
            _languageTile(dialogContext, 'ru', 'Русский'),
          ],
        ),
      ),
    );
  }

  Widget _languageTile(
    BuildContext dialogContext,
    String code,
    String label,
  ) {
    return ListTile(
      title: Text(label),
      trailing: widget.currentLanguage == code
          ? const Icon(Icons.check, color: Color(0xFF8B5CF6))
          : null,
      onTap: () {
        widget.onLanguageChanged(code);
        Navigator.pop(dialogContext);
      },
    );
  }
}
