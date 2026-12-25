
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class ProfileScreen extends StatelessWidget {
  final String currentLanguage;
  final ValueChanged<String> onLanguageChanged;

  const ProfileScreen({
    super.key,
    this.currentLanguage = 'az',
    this.onLanguageChanged = _defaultLanguageChanged,
  });

  static void _defaultLanguageChanged(String value) {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),
          const CircleAvatar(
            radius: 48,
            backgroundColor: Color(0xFFE0EAFF),
            child: Icon(
              Icons.person,
              size: 55,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Core Connect istifadəçisi',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            '@username',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 30),
          _profileOption(
            icon: Icons.edit_outlined,
            title: 'Profili redaktə et',
            onTap: () => _showMessage(context),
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
              value: currentLanguage,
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
                  onLanguageChanged(value);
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
                applicationVersion: '1.0.0',
                children: const [
                  SizedBox(height: 16),
                  Text('Yaradan: Maarif Mammedov'),
                  SizedBox(height: 8),
                  Text('Köməkçi: ChatGPT'),
                  SizedBox(height: 8),
                  Text('Sponsorluq: Hələ yoxdur'),
                ],
              );
            },
          ),
        ],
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
