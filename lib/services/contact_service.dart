
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ContactService {
  ContactService._();

  static final ContactService instance = ContactService._();

  static const String _storageKey = 'core_connect_contacts';

  final List<String> _contacts = [];

  bool _loaded = false;

  List<String> get contacts => List.unmodifiable(_contacts);

  Future<void> loadContacts() async {
    if (_loaded) return;

    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_storageKey);

    if (data != null) {
      try {
        final decoded = jsonDecode(data) as List<dynamic>;
        _contacts
          ..clear()
          ..addAll(decoded.map((item) => item.toString()));
      } catch (_) {
        _contacts.clear();
      }
    }

    _loaded = true;
  }

  Future<bool> addContact(String name) async {
    await loadContacts();

    final cleanedName = name.trim();

    if (cleanedName.isEmpty) return false;

    final exists = _contacts.any(
      (item) => item.toLowerCase() == cleanedName.toLowerCase(),
    );

    if (exists) return false;

    _contacts.add(cleanedName);
    await _save();

    return true;
  }

  Future<void> removeContact(String name) async {
    await loadContacts();

    _contacts.removeWhere(
      (item) => item == name,
    );

    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _storageKey,
      jsonEncode(_contacts),
    );
  }
}
