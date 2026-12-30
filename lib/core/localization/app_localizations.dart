
import 'package:flutter/widgets.dart';

class AppLocalizations {
  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  final String languageCode;

  AppLocalizations(this.languageCode);

  static const Map<String, Map<String, String>> translations = {
    'az': {
      'appName': 'Core Connect',
      'search': 'Mesajlarda axtar...',
      'chats': 'Çatlar',
      'calls': 'Zənglər',
      'contacts': 'Kontaktlar',
      'profile': 'Profil',
      'newChat': 'Yeni söhbət',
      'enterName': 'Kontaktın adını daxil et',
      'create': 'Yarat',
      'cancel': 'Ləğv et',
      'empty': 'Hələ söhbət yoxdur',
      'language': 'Dil',
      'groups': 'Qruplar',
      'announcements': 'Elanlar',
      'addContact': 'Kontakt əlavə et',
      'loadError': 'Söhbətlər yüklənmədi',
      'checkInternet': 'İnternet bağlantınızı yoxlayın.',
    },
    'en': {
      'appName': 'Core Connect',
      'search': 'Search messages...',
      'chats': 'Chats',
      'calls': 'Calls',
      'contacts': 'Contacts',
      'profile': 'Profile',
      'newChat': 'New chat',
      'enterName': 'Enter contact name',
      'create': 'Create',
      'cancel': 'Cancel',
      'empty': 'No chats yet',
      'language': 'Language',
      'groups': 'Groups',
      'announcements': 'Announcements',
      'addContact': 'Add contact',
      'loadError': 'Chats could not be loaded',
      'checkInternet': 'Check your internet connection.',
    },
    'tr': {
      'appName': 'Core Connect',
      'search': 'Mesajlarda ara...',
      'chats': 'Sohbetler',
      'calls': 'Aramalar',
      'contacts': 'Kişiler',
      'profile': 'Profil',
      'newChat': 'Yeni sohbet',
      'enterName': 'Kişi adını gir',
      'create': 'Oluştur',
      'cancel': 'İptal',
      'empty': 'Henüz sohbet yok',
      'language': 'Dil',
      'groups': 'Gruplar',
      'announcements': 'Duyurular',
      'addContact': 'Kişi ekle',
      'loadError': 'Sohbetler yüklenemedi',
      'checkInternet': 'İnternet bağlantınızı kontrol edin.',
    },
    'ru': {
      'appName': 'Core Connect',
      'search': 'Поиск сообщений...',
      'chats': 'Чаты',
      'calls': 'Звонки',
      'contacts': 'Контакты',
      'profile': 'Профиль',
      'newChat': 'Новый чат',
      'enterName': 'Введите имя контакта',
      'create': 'Создать',
      'cancel': 'Отмена',
      'empty': 'Пока нет чатов',
      'language': 'Язык',
      'groups': 'Группы',
      'announcements': 'Объявления',
      'addContact': 'Добавить контакт',
      'loadError': 'Не удалось загрузить чаты',
      'checkInternet': 'Проверьте подключение к интернету.',
    },
    'es': {
      'appName': 'Core Connect',
      'search': 'Buscar mensajes...',
      'chats': 'Chats',
      'calls': 'Llamadas',
      'contacts': 'Contactos',
      'profile': 'Perfil',
      'newChat': 'Nuevo chat',
      'enterName': 'Introduce el nombre',
      'create': 'Crear',
      'cancel': 'Cancelar',
      'empty': 'Todavía no hay chats',
      'language': 'Idioma',
      'groups': 'Grupos',
      'announcements': 'Anuncios',
      'addContact': 'Añadir contacto',
      'loadError': 'No se pudieron cargar los chats',
      'checkInternet': 'Comprueba tu conexión a internet.',
    },
  };

  String get(String key) {
    return translations[languageCode]?[key] ??
        translations['en']![key] ??
        key;
  }
}


class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      ['az', 'en', 'tr', 'ru', 'es'].contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
