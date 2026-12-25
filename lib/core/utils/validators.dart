
class Validators {
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email ünvanını daxil et';
    }

    final pattern = RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    );

    if (!pattern.hasMatch(value.trim())) {
      return 'Düzgün email ünvanı daxil et';
    }

    return null;
  }

  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Şifrəni daxil et';
    }

    if (value.length < 8) {
      return 'Şifrə ən azı 8 simvol olmalıdır';
    }

    return null;
  }

  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'İstifadəçi adını daxil et';
    }

    if (value.trim().length < 3) {
      return 'İstifadəçi adı ən azı 3 simvol olmalıdır';
    }

    return null;
  }
}
