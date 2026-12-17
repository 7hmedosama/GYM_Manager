import 'package:flutter_test/flutter_test.dart';
import 'package:gym/core/utils/validators.dart';

void main() {
  group('Input Validators Tests', () {
    test('Required validator returns error on null or empty', () {
      expect(Validators.required(null, field: 'الاسم'), isNotNull);
      expect(Validators.required('', field: 'الاسم'), isNotNull);
      expect(Validators.required('   ', field: 'الاسم'), isNotNull);
      expect(Validators.required('أحمد', field: 'الاسم'), isNull);
    });

    test('Email validator validates standard format', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('invalid-email'), isNotNull);
      expect(Validators.email('test@gym'), isNotNull);
      expect(Validators.email('owner@gym.com'), isNull);
      expect(Validators.email('staff.member@domain.co'), isNull);
    });

    test('Phone validator validates Egyptian phone format (01xxxxxxxxx)', () {
      expect(Validators.phone(''), isNotNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('0201234567'), isNotNull);
      expect(Validators.phone('01012345678'), isNull); // Vodafone
      expect(Validators.phone('01112345678'), isNull); // Etisalat
      expect(Validators.phone('01212345678'), isNull); // Orange
      expect(Validators.phone('01512345678'), isNull); // WE
    });

    test('Amount validator rejects non-positive or non-numbers', () {
      expect(Validators.amount(''), isNotNull);
      expect(Validators.amount('abc'), isNotNull);
      expect(Validators.amount('-50'), isNotNull);
      expect(Validators.amount('0'), isNotNull);
      expect(Validators.amount('100'), isNull);
      expect(Validators.amount('250.50'), isNull);
    });

    test('Days validator rejects zero or negative days', () {
      expect(Validators.days('0'), isNotNull);
      expect(Validators.days('-10'), isNotNull);
      expect(Validators.days('30'), isNull);
    });
  });
}
