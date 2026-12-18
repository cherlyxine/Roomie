import 'package:roomie/widgets/scene.dart';
import "package:flutter/services.dart";
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:roomie/main.dart';
import 'package:roomie/widgets/ui.dart';
import 'package:roomie/services/sound.dart';

void main() {
  test('overnight window and exclusive end', () {
    expect(inQuiet(23 * 60, 1320, 420), true);
    expect(inQuiet(0, 1320, 420), true);
    expect(inQuiet(420, 1320, 420), false);
    expect(inQuiet(720, 1320, 420), false);
  });
  test('no missing cents', () {
    expect(List.generate(3, (i) => share(1000, 3, i)), [334, 333, 333]);
  });
  test('PCM amplitude', () {
    expect(dbfs(Uint8List(20)), -96);
    expect(dbfs(Uint8List.fromList([0, 64, 0, 64])), closeTo(-6.02, .01));
  });
  test('weekly rollover', () {
    expect(week(DateTime(2027, 1, 1)), '2026-12-28');
  });
  testWidgets('walk through household and update data', (t) async {
    SharedPreferences.setMockInitialValues({});
    await db.init();
    await (FontLoader(
      "DM",
    )..addFont(rootBundle.load("assets/DMSans_400Regular.ttf"))).load();
    await t.binding.setSurfaceSize(const Size(380, 828));
    await t.pumpWidget(const Roomie());
    await t.pumpAndSettle();
    Future<void> tap(String label) async {
      final f = find.text(label).last;
      if (f.evaluate().isEmpty) {
        await t.drag(find.byType(ListView).last, const Offset(0, -450));
        await t.pumpAndSettle();
      }
      await t.ensureVisible(f);
      await t.pumpAndSettle();
      await t.tap(f);
      await t.pumpAndSettle();
    }

    expect(find.text('Set up your profile'), findsNothing);
    await tap('Create a household');
    expect(find.text('Give your home a name'), findsOneWidget);
    await tap('Set up your profile');
    await t.enterText(
      find.widgetWithText(TextFormField, 'Display name'),
      'Taylor',
    );
    await tap('Save changes');

    await t.enterText(find.byType(TextFormField), 'Maple');
    await tap('Continue');
    await t.enterText(find.byType(TextField), 'friend@example.org');
    await tap('Add invite draft');
    await tap('Review');
    await tap('Go to my home');
    await tap('Skip tour');
    expect(db.home['name'], 'Maple');
    expect(db.me['name'], 'Taylor');
    await tap('Calendar');
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Guest visit');
    await tap('Add to calendar');
    expect(db.all('event').length, 1);
    await t.tap(find.byIcon(Icons.delete_outline));
    await t.pumpAndSettle();
    await tap('Confirm');
    expect(db.all('event'), isEmpty);
    await tap('Together');
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Tidy living room?');
    await tap('Share with the house');
    await tap('Works for me  0');
    await tap('Let’s discuss  0');
    expect(db.all('topic').single['v_me'], 2);
    await tap('Home');
    await tap('Quiet hours');
    expect(
      find.text('Microphone PoC'),
      const bool.fromEnvironment('SHOW_NOISE_POC')
          ? findsOneWidget
          : findsNothing,
    );
    await tap('Maximum -35 dBFS  •  Edit');
    await t.tap(find.byType(Slider));
    await t.pumpAndSettle();
    await tap('Save changes');
    expect(db.home['limit'], -40);
    await t.pageBack();
    await t.pumpAndSettle();
    await db.leave();
    await t.pumpAndSettle();
    await tap('I have an invite code');
    await t.enterText(find.byType(TextField), 'INVALID');
    await tap('Open demo house');
    expect(find.text('Enter MAPLE-24 to open the demo house.'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'MAPLE-24');
    await tap('Open demo house');
    await tap('Skip tour');
    expect(db.people.length, 4);
    await t.drag(find.byType(Scene), const Offset(24, 0));
    await t.pumpAndSettle();
    await t.tap(find.byType(Scene));
    await t.pumpAndSettle();
    expect(find.text('Weekly rhythm'), findsOneWidget);
    await tap('Use individual assignments');
    await tap('Maya');
    expect(owner(db.rows['t00']!), 'm0');
    await tap('Calendar');
    await tap('Together');
    await tap('Let’s discuss  0');
    expect(find.text('Let’s discuss  1'), findsOneWidget);
    await tap('Profile');
    await tap('Home');
    await tap('Shopping');
    await t.enterText(find.byType(TextField), 'Coffee');
    await t.tap(find.byIcon(Icons.add));
    await t.pumpAndSettle();
    expect(db.all('item').last['name'], 'Coffee');
    await t.pageBack();
    await t.pumpAndSettle();
    await tap('Expenses');
    await tap('Add a bill');
    await t.enterText(find.byType(TextField).first, 'Energy');
    await t.enterText(find.byType(TextField).last, '10.01');
    await t.pumpAndSettle();
    await tap('Save bill');
    expect(db.all('bill').single['total'], 1001);
    await t.pageBack();
    await t.pumpAndSettle();
    final restored = House();
    await restored.init();
    expect(restored.all('item').last['name'], 'Coffee');
  });
}
