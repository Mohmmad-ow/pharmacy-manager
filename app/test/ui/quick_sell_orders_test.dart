// The counter's common items and change calculator, and order templates.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';
import 'm2_flow_test.dart' show en, settle, stock;

void main() {
  for (final (name, size) in [
    ('PC', const Size(1366, 768)),
    ('phone', const Size(411, 890)),
  ]) {
    testWidgets('$name: a common item is one tap, then the change', (t) async {
      final s = testServices();
      final id = await stock(t, s, name: 'Amoxil');
      await pumpApp(t, prefs: en, services: s, size: size);

      final button = find.byKey(Key('common-$id'));
      await t.tap(button);
      await settle(t);
      await t.tap(button);
      await settle(t);
      expect(t.widget<Text>(find.byKey(const Key('line-qty-0'))).data, '2');

      // Two boxes at 5,000.
      final field = find.byKey(const Key('cash-received'));
      String change() =>
          t.widget<Text>(find.byKey(const Key('change-due'))).data!;
      expect(change(), '—');
      await t.ensureVisible(field);
      await t.enterText(field, '4000');
      await settle(t);
      expect(find.text('Still missing'), findsOne);
      expect(change(), 'IQD 6,000');
      final note = find.byKey(const Key('cash-25000'));
      await t.ensureVisible(note);
      await t.tap(note);
      await settle(t);
      expect(find.text('Change to return'), findsOne);
      expect(change(), 'IQD 15,000');

      await t.tap(find.byKey(const Key('complete-sale')));
      await settle(t);
      expect(find.textContaining('Change to return: IQD 15,000'), findsOne);
      await t.tap(find.text('Close'));
      await settle(t);
      // The next customer starts with an empty calculator.
      await t.tap(find.byKey(Key('common-$id')));
      await settle(t);
      expect(change(), '—');
      expect(t.takeException(), isNull);
    });

    testWidgets('$name: write a template, then order from it', (t) async {
      final s = testServices();
      final id = await stock(t, s, name: 'Amoxil', boxes: 0, minStock: 40);
      await pumpApp(t, prefs: en, services: s, size: size);
      if (size.width < 900) {
        await t.tap(find.byTooltip('Open navigation menu'));
        await settle(t);
      }
      await t.tap(find.text('Reorder list'));
      await settle(t);

      await t.tap(find.byKey(const Key('add-template')));
      await settle(t);
      await t.tap(find.byKey(const Key('add-items')));
      await settle(t);
      await t.tap(find.byKey(Key('item-$id')));
      await settle(t);
      await t.enterText(find.byKey(const Key('items-search')), 'Gauze');
      await settle(t);
      await t.tap(find.byKey(const Key('add-typed')));
      await settle(t);
      await t.tap(find.byKey(const Key('items-done')));
      await settle(t);
      await t.enterText(find.byKey(const Key('order-qty-1')), '7');

      // It needs a name.
      await t.tap(find.byKey(const Key('save-template')));
      await settle(t);
      expect(find.text('Give the template a name'), findsOne);
      await t.enterText(find.byKey(const Key('template-name')), 'Weekly');
      await t.tap(find.byKey(const Key('save-template')));
      await settle(t);

      await t.tap(find.text('Weekly'));
      await settle(t);
      await t.tap(find.byKey(const Key('send-order')));
      await settle(t);
      final text = t.widget<SelectableText>(find.byType(SelectableText)).data!;
      expect(text, contains('• Amoxil 500 mg — 4 box'));
      expect(text, contains('• Gauze'));
      expect(text, contains('— 7 box'));
      await t.tap(find.text('Copy'));
      await settle(t);

      // Unsaved changes are asked about before leaving.
      await t.tap(find.byKey(const Key('order-remove-1')));
      await settle(t);
      await t.pageBack();
      await settle(t);
      expect(find.textContaining('Leave without saving?'), findsOne);
      await t.tap(find.text('Leave'));
      await settle(t);
      expect(find.text('Weekly'), findsOne);
      expect(find.text('2 items · 1 running low'), findsNothing);

      // A supplier's list can be changed too.
      await t.ensureVisible(find.text('Customize'));
      await t.tap(find.text('Customize'));
      await settle(t);
      expect(find.byKey(const Key('order-qty-0')), findsOne);
      expect(t.takeException(), isNull);
    });
  }
}
