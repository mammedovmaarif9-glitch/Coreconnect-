import 'package:flutter/material.dart';

import '../../../../core/theme/app_background.dart';
import '../../../../services/contact_service.dart';
import '../group_service.dart';

class CreateGroupScreen extends StatefulWidget {
  const CreateGroupScreen({super.key});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController _nameController = TextEditingController();
  final Set<String> _selectedUids = {};
  bool _loading = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF20243B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          content: Text(
            message,
            style: const TextStyle(color: Colors.white),
          ),
        ),
      );
  }

  Future<void> _createGroup() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage('Qrupun adını daxil et.');
      return;
    }

    if (_selectedUids.isEmpty) {
      _showMessage('Ən azı bir kontakt seç.');
      return;
    }

    setState(() => _loading = true);

    try {
      final groupId = await GroupService.instance.createGroup(
        name: name,
        memberUids: _selectedUids.toList(),
      );

      if (!mounted) return;
      Navigator.pop(context, groupId);
    } catch (e) {
      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          'Qrup yarat',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: AppBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: TextField(
                  controller: _nameController,
                  maxLength: 60,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    counterStyle: TextStyle(color: Colors.white38),
                    labelText: 'Qrupun adı',
                    labelStyle: TextStyle(color: Colors.white70),
                    hintText: 'Məsələn: Dostlar',
                    hintStyle: TextStyle(color: Colors.white38),
                    prefixIcon: Icon(
                      Icons.groups_rounded,
                      color: Color(0xFFB69CFF),
                    ),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.all(17),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  const Icon(
                    Icons.people_alt_rounded,
                    color: Color(0xFFB69CFF),
                    size: 20,
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Kontaktlar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF9B72F5).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFB69CFF).withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'Seçilib: ${_selectedUids.length}',
                      style: const TextStyle(
                        color: Color(0xFFD4C4FF),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: ContactService.instance.watchContacts(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const Center(
                      child: Text(
                        'Kontaktları yükləmək mümkün olmadı.',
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

                  final contacts = snapshot.data ?? [];

                  if (contacts.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 52,
                              color: Color(0xFFB69CFF),
                            ),
                            const SizedBox(height: 15),
                            const Text(
                              'Kontakt yoxdur',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              'Qrup yaratmaq üçün əvvəlcə kontakt əlavə et.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: contacts.length,
                    itemBuilder: (context, index) {
                      final contact = contacts[index];
                      final uid = contact['uid']?.toString() ?? '';
                      final name =
                          contact['username']?.toString() ?? 'İstifadəçi';
                      final photoUrl = contact['photoUrl']?.toString();
                      final selected = _selectedUids.contains(uid);

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 9),
                        child: Container(
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFF9B72F5)
                                    .withValues(alpha: 0.15)
                                : Colors.white.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: selected
                                  ? const Color(0xFFB69CFF)
                                      .withValues(alpha: 0.55)
                                  : Colors.white.withValues(alpha: 0.10),
                            ),
                          ),
                          child: CheckboxListTile(
                            value: selected,
                            activeColor: const Color(0xFF9B72F5),
                            checkColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 5,
                            ),
                            secondary: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    Color(0xFFB69CFF),
                                    Color(0xFF42D9FF),
                                  ],
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 23,
                                backgroundColor: const Color(0xFF6245A8),
                                backgroundImage:
                                    photoUrl != null && photoUrl.isNotEmpty
                                        ? NetworkImage(photoUrl)
                                        : null,
                                child: photoUrl == null || photoUrl.isEmpty
                                    ? Text(
                                        name.isNotEmpty
                                            ? name[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      )
                                    : null,
                              ),
                            ),
                            title: Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              contact['publicId']?.toString() ?? '',
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                            onChanged: uid.isEmpty
                                ? null
                                : (value) {
                                    setState(() {
                                      if (value == true) {
                                        _selectedUids.add(uid);
                                      } else {
                                        _selectedUids.remove(uid);
                                      }
                                    });
                                  },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF9B72F5),
                        Color(0xFF3B70B8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF8B5CF6).withValues(alpha: 0.28),
                        blurRadius: 17,
                      ),
                    ],
                  ),
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _createGroup,
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      disabledBackgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(17),
                      ),
                    ),
                    icon: _loading
                        ? const SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Icon(Icons.group_add_rounded),
                    label: Text(
                      _loading ? 'Yaradılır...' : 'Qrup yarat',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
