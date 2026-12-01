import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:savaira/data/local/local_json_storage.dart';
import 'package:savaira/main.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    LocalJsonStorage.useMemoryOnly = true;
    await LocalJsonStorage.clearAll();
  });

  testWidgets(
      'Savaira App Login, Session, User 2 Credential Gate, Auto-Lock & Logout flow',
      (WidgetTester tester) async {
    // Configure Tecno Spark narrow logical screen dimensions (360x800)
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const ProviderScope(child: SavairaApp()));
    await tester.pumpAndSettle();

    // 1. Starts on Login screen asking for username & password
    expect(find.text('Username'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // 2. Log in as Savaira (savaira / s12345678)
    await tester.enterText(find.byType(TextField).at(0), 'savaira');
    await tester.enterText(find.byType(TextField).at(1), 's12345678');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // 3. Today screen renders cleanly with zero overflows
    expect(find.text('Savaira 😊'), findsOneWidget);
    expect(find.text("Today's Progress"), findsOneWidget);
    expect(find.text("Today's Tasks"), findsOneWidget);

    // 4. Switch to Goals tab & verify zero overflow
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(find.text('My Goals 🎯'), findsOneWidget);
    expect(find.text('Improve English'), findsOneWidget);

    // 5. Switch to Namaz tab & verify zero overflow on PrayerCards / Date / Dua
    await tester.tap(find.text('Namaz'));
    await tester.pumpAndSettle();
    expect(find.text('Fajr'), findsOneWidget);
    expect(find.text('اللهم تقبل منا'), findsOneWidget);

    // 6. Switch to User 2 tab -> Locked gate asking Username & Password
    await tester.tap(find.text('User 2'));
    await tester.pumpAndSettle();
    expect(
        find.text('Enter username and password to access User 2\'s space'),
        findsOneWidget);

    // Unlock using Ibrahim's credentials (ibrahim / i12345678)
    await tester.enterText(find.byType(TextField).at(0), 'ibrahim');
    await tester.enterText(find.byType(TextField).at(1), 'i12345678');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Verify User 2 unlocked space shows Ibrahim + Namaz without overflow
    expect(find.text('Hello, Ibrahim 💕'), findsOneWidget);
    await tester.tap(find.text('Namaz').last);
    await tester.pumpAndSettle();
    expect(find.text('Fajr'), findsOneWidget);

    // 7. Leaving User 2 tab automatically re-locks User 2!
    await tester.tap(find.text('Today').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('User 2'));
    await tester.pumpAndSettle();
    expect(
        find.text('Enter username and password to access User 2\'s space'),
        findsOneWidget);
  });

  testWidgets('Savaira App responsive check on S21 Ultra (1080x2400)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({'savaira_active_user_id': 'ibrahim'});
    await tester.pumpWidget(const ProviderScope(child: SavairaApp()));
    await tester.pumpAndSettle();

    // Session persisted -> opens directly into Ibrahim's Today screen
    expect(find.text('Ibrahim 😊'), findsOneWidget);
    expect(find.text('Deep Work: System Architecture'), findsOneWidget);

    // Test Logout flow via Profile
    await tester.tap(find.text('I'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();

    // Logged out back to Login screen
    expect(find.text('Login'), findsOneWidget);
  });
}
