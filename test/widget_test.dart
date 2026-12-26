import 'package:flutter_test/flutter_test.dart';
import 'package:core_connect/core/utils/validators.dart';

void main() {
  group('Core Connect validators', () {
    test('Yanlış email qəbul edilməməlidir', () {
      expect(Validators.email('yanlis-email'), isNotNull);
    });

    test('Düzgün email qəbul edilməlidir', () {
      expect(Validators.email('test@example.com'), isNull);
    });

    test('Qısa şifrə qəbul edilməməlidir', () {
      expect(Validators.password('123'), isNotNull);
    });

    test('Qısa istifadəçi adı qəbul edilməməlidir', () {
      expect(Validators.username('ab'), isNotNull);
    });
  });
}
