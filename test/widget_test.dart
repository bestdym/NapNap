import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napnap/app.dart';

void main() {
  testWidgets('NapNapApp renders home placeholder', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: NapNapApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ekosistem NapNap Siap!'), findsOneWidget);
  });
}
