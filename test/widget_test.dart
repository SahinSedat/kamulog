// Kamulog V2 — Temel widget testi.
//
// Proje iskeleti aşamasında yer tutucu olarak bırakılmıştır.
// Feature modülleri oluşturuldukça testler eklenecektir.

import 'package:flutter_test/flutter_test.dart';
import 'package:kamulog_v2_app/app.dart';

void main() {
  testWidgets('KamulogApp renders without crashing', (tester) async {
    await tester.pumpWidget(const KamulogApp());
    // Splash ekranının yüklendiğini doğrula.
    expect(find.text('KAMULOG'), findsOneWidget);
  });
}
