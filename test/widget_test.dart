import 'package:flutter_test/flutter_test.dart';

import 'package:cek_jalan/main.dart';

void main() {
  testWidgets('CekJalanApp smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const CekJalanApp());

    expect(find.text('CekJalan — Setup Proyek Siap'), findsOneWidget);
  });
}
