import 'package:flutter/material.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
      appBar: AppBar(
        title: const Text('Qrup yarat'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _nameController,
              maxLength: 60,
              decoration: const InputDecoration(
                labelText: 'Qrupun adı',
                hintText: 'Məsələn: Dostlar',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.group),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Kontaktlar — seçilən: ${_selectedUids.length}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: ContactService.instance.watchContacts(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Kontaktları yükləmək mümkün olmadı.'),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final contacts = snapshot.data ?? [];

                if (contacts.isEmpty) {
                  return const Center(
                    child: Text('Əvvəlcə kontakt əlavə et.'),
                  );
                }

                return ListView.builder(
                  itemCount: contacts.length,
                  itemBuilder: (context, index) {
                    final contact = contacts[index];
                    final uid = contact['uid']?.toString() ?? '';
                    final name =
                        contact['username']?.toString() ?? 'İstifadəçi';
                    final photoUrl = contact['photoUrl']?.toString();
                    final selected = _selectedUids.contains(uid);

                    return CheckboxListTile(
                      value: selected,
                      secondary: CircleAvatar(
                        backgroundImage:
                            photoUrl != null && photoUrl.isNotEmpty
                                ? NetworkImage(photoUrl)
                                : null,
                        child: photoUrl == null || photoUrl.isEmpty
                            ? Text(
                                name.isNotEmpty
                                    ? name[0].toUpperCase()
                                    : '?',
                              )
                            : null,
                      ),
                      title: Text(name),
                      subtitle: Text(
                        contact['publicId']?.toString() ?? '',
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
                    );
                  },
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _loading ? null : _createGroup,
                  icon: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.group_add),
                  label: Text(
                    _loading ? 'Yaradılır...' : 'Qrup yarat',
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
