
class AppLocalizations {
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
    },
  };

  String get(String key) {
    return translations[languageCode]?[key] ??
        translations['en']![key] ??
        key;
  }
}
