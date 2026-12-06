import 'package:flutter_test/flutter_test.dart';
import 'package:stokogen_mobile/shared/design_system/design_system.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('NeuButton fires onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [NeuColors.lightTheme]),
        home: Scaffold(
          body: NeuButton(label: 'Go', onPressed: () => taps++),
        ),
      ),
    );
    await tester.tap(find.text('Go'));
    expect(taps, 1);
  });
}
