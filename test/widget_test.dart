import 'package:flutter_test/flutter_test.dart';
import 'package:watermark_remover_app/main.dart';

void main() {
  testWidgets('WatermarkRemoverApp renders home tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const WatermarkRemoverApp());
    expect(find.text('无痕去水印'), findsWidgets);
    expect(find.text('去水印'), findsOneWidget);
    expect(find.text('历史'), findsOneWidget);
    expect(find.text('设置'), findsOneWidget);
  });
}
