
import 'package:flutter_test/flutter_test.dart';
import 'package:absensi_tk/main.dart';

void main() {
  testWidgets('ABSENSI TK menampilkan halaman login', (tester) async {
    await tester.pumpWidget(const AbsensiTkApp());

    expect(find.text('ABSENSI TK'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });
}
