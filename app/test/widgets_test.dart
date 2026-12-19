import 'package:encore/core/theme.dart';
import 'package:encore/widgets/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget wrap(Widget child) => MaterialApp(theme: EncoreTheme.light(), home: Scaffold(body: Center(child: child)));

void main() {
  testWidgets('RatingField blocks submit until rated, then reports the tapped star', (tester) async {
    final key = GlobalKey<FormState>();
    var rating = 0;
    await tester.pumpWidget(wrap(Form(key: key, child: RatingField(onChanged: (v) => rating = v))));
    expect(key.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Please rate the experience'), findsOneWidget);

    await tester.tap(find.byTooltip('4'));
    await tester.pump();
    expect(rating, 4);
    expect(key.currentState!.validate(), isTrue);
  });

  testWidgets('CountdownText says Tomorrow / Done', (tester) async {
    await tester.pumpWidget(wrap(Column(children: [
      CountdownText(DateTime.now().add(const Duration(days: 1))),
      CountdownText(DateTime.now().subtract(const Duration(days: 3))),
    ])));
    expect(find.text('Tomorrow'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('CategoryFilterBar reports the chosen category', (tester) async {
    String? picked = 'none';
    await tester.pumpWidget(wrap(CategoryFilterBar(selected: null, onSelected: (c) => picked = c?.label)));
    await tester.tap(find.byKey(const Key('category_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Concert').last);
    await tester.pumpAndSettle();
    expect(picked, 'Concert');
  });
}
