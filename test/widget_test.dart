import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:savaira/core/services/notification_service.dart';
import 'package:savaira/data/local/local_json_storage.dart';
import 'package:savaira/main.dart';
import 'package:savaira/providers/app_providers.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    LocalJsonStorage.useMemoryOnly = true;
    NotificationService.disableInTests = true;
    await LocalJsonStorage.clearAll();
  });

  testWidgets(
      'Ourday App Login, Sidebar Logo, User 2 Setup/Hash Gate, Auto-Lock & Logout flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [useFirebaseProvider.overrideWithValue(false)],
        child: const OurdayApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Login screen renders "Ourday" branding & Email/Password fields
    expect(find.text('Ourday'), findsOneWidget);
    expect(find.text('Email Address'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);

    // 2. Log in
    await tester.enterText(find.byType(TextField).at(0), 'savaira@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret123');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();

    // 3. Today screen renders cleanly with "Ourday" sidebar logo
    expect(find.text('Ourday'), findsOneWidget);
    expect(find.text('Savaira 😊'), findsOneWidget);
    expect(find.text("Today's Progress"), findsOneWidget);
    expect(find.text("Today's Tasks"), findsOneWidget);

    // 4. Switch to Goals tab & verify zero overflow
    await tester.tap(find.text('Goals'));
    await tester.pumpAndSettle();
    expect(find.text('My Goals 🎯'), findsOneWidget);

    // 5. Switch to Namaz tab & verify zero overflow
    await tester.tap(find.text('Namaz'));
    await tester.pumpAndSettle();
    expect(find.text('Fajr'), findsOneWidget);
    expect(find.text('اللهم تقبل منا'), findsOneWidget);

    // 6. Switch to User 2 tab -> First-time salted hash setup
    await tester.tap(find.text('User 2'));
    await tester.pumpAndSettle();
    expect(find.text('Set Up User 2 Lock'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'Ibrahim');
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.tap(find.text('Save Lock & Continue'));
    await tester.pumpAndSettle();

    expect(find.text('View-Only Space'), findsOneWidget);

    // 7. Leaving User 2 tab automatically re-locks User 2 with salted hash gate!
    await tester.tap(find.text('Today').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('User 2'));
    await tester.pumpAndSettle();
    expect(find.text('Enter name and PIN to access User 2\'s space'), findsOneWidget);

    // Verify salted hash unlocks with exact credentials
    await tester.enterText(find.byType(TextField).at(0), 'ibrahim');
    await tester.enterText(find.byType(TextField).at(1), '1234');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('View-Only Space'), findsOneWidget);

    // 8. Navigate to Today -> Profile -> Logout works cleanly
    await tester.tap(find.text('Today').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('S'));
    await tester.pumpAndSettle();
    expect(find.text('Profile & Settings'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);

    // 9. Second Login -> Navigate -> Logout -> Third Login cycle (verifies no _dependents.isEmpty crash)
    await tester.enterText(find.byType(TextField).at(0), 'savaira@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret123');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Savaira 😊'), findsOneWidget);

    await tester.tap(find.text('Namaz'));
    await tester.pumpAndSettle();
    expect(find.text('Fajr'), findsOneWidget);

    await tester.tap(find.text('Today').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('S'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(find.text('Login'), findsOneWidget);

    await tester.enterText(find.byType(TextField).at(0), 'savaira@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'secret123');
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    expect(find.text('Savaira 😊'), findsOneWidget);
  });

  testWidgets('Ourday App responsive check on S21 Ultra (1080x2400)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [useFirebaseProvider.overrideWithValue(false)],
        child: const OurdayApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ourday'), findsOneWidget);
  });
}
