import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:factory_employee_client_poc/app_localization.dart';

void main() {
  group('app language', () {
    test('English is the default and Hindi can be selected', () {
      final AppLocaleController controller = AppLocaleController();

      expect(controller.locale, const Locale('en'));
      controller.setLocale(const Locale('hi'));
      expect(controller.locale, const Locale('hi'));

      controller.dispose();
    });

    test('the selected locale chooses the corresponding interface text', () {
      expect(
        appText(const Locale('en'), 'Employee directory', 'कर्मचारी सूची'),
        'Employee directory',
      );
      expect(
        appText(const Locale('hi'), 'Employee directory', 'कर्मचारी सूची'),
        'कर्मचारी सूची',
      );
      expect(localizedText(const Locale('hi'), 'Attendance register'), 'उपस्थिति रजिस्टर');
    });

    test('unsupported locales fall back to English', () {
      expect(
        appText(const Locale('fr'), 'Sign in', 'साइन इन करें'),
        'Sign in',
      );
    });
  });
}
