import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ticktacktoe/app.dart';

void main() {
  testWidgets(
    'Home uses dark Material 3 and English LTR on a light RTL device',
    (tester) async {
      final dispatcher = tester.platformDispatcher;
      dispatcher.platformBrightnessTestValue = Brightness.light;
      dispatcher.localesTestValue = const [Locale('ar')];
      addTearDown(dispatcher.clearPlatformBrightnessTestValue);
      addTearDown(dispatcher.clearLocalesTestValue);

      await tester.pumpWidget(const TickTackToeApp());

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.title, 'Tick Tack Toe');

      final heading = find.text('Tick Tack Toe');
      expect(heading, findsOneWidget);
      final context = tester.element(heading);
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(Theme.of(context).useMaterial3, isTrue);
      expect(Localizations.localeOf(context).languageCode, 'en');
      expect(Directionality.of(context), TextDirection.ltr);
    },
  );
}
