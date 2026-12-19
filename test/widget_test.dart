import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:master_pro/main.dart';

void main() {
  testWidgets('MASTER-PRO calculator opens', (WidgetTester tester) async {
    await tester.pumpWidget(const MasterProApp());

    expect(find.text('MASTER-PRO'), findsOneWidget);
    expect(find.text('СТРОИТЕЛЬНЫЙ КАЛЬКУЛЯТОР'), findsOneWidget);
    expect(find.text('Выбери материал'), findsOneWidget);
  });
}
