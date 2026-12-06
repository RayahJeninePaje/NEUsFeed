import 'dart:ui' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:neusfeed_cics/app.dart';

void main() {
  testWidgets('NEUsFeed app launches', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const NEUsFeedApp());
    expect(find.byType(NEUsFeedApp), findsOneWidget);
  });
}
