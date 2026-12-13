import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:napnap/app.dart';

void main() {
  testWidgets('NapNapApp renders Peta & Daftar Alarm screen', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: NapNapApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Nap Nap'), findsOneWidget);
    expect(find.text('Daftar Alarm'), findsOneWidget);
    expect(find.text('2 Aktif'), findsOneWidget);
    expect(find.text('Jl. Proklamasi Blok M'), findsOneWidget);
  });
}
