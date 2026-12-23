// The sales counter on a phone: the keyboard opens only when asked for, and
// never leaves the cart without room.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';

import '../support/test_app.dart';
import 'm2_flow_test.dart' show en, settle, stock;

const phone = Size(411, 890);
const search = Key('sell-search');
const complete = Key('complete-sale');

FocusNode searchFocus(WidgetTester t) =>
    t.widget<TextField>(find.byKey(search)).focusNode!;

/// Opens or closes the on-screen keyboard.
Future<void> keyboard(WidgetTester t, double height) async {
  t.view.viewInsets = FakeViewPadding(bottom: height);
  await settle(t);
}

void main() {
  testWidgets('a phone opens the counter without the keyboard', (t) async {
    await pumpApp(t, prefs: en, size: phone);
    expect(searchFocus(t).hasFocus, isFalse);
  });

  testWidgets('a tablet is ready for a scanner', (t) async {
    await pumpApp(t, prefs: en, size: const Size(800, 1200));
    expect(searchFocus(t).hasFocus, isTrue);
  });

  testWidgets('a phone keeps room for the cart while typing', (t) async {
    final s = testServices();
    await stock(t, s, name: 'Amoxil', barcode: '9501101530003');
    await pumpApp(t, prefs: en, services: s, size: phone);

    await t.tap(find.byKey(search));
    await keyboard(t, 336);
    await t.enterText(find.byKey(search), '9501101530003');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);

    // Ready for the next one, with the new line and the button in view.
    expect(searchFocus(t).hasFocus, isTrue);
    final top = phone.height - 336;
    expect(find.byKey(const Key('line-qty-0')).hitTestable(), findsOne);
    expect(find.byKey(complete).hitTestable(), findsOne);
    expect(t.getBottomLeft(find.byKey(complete)).dy, lessThan(top));

    // The payment details follow the lines, a scroll away at most.
    await t.ensureVisible(find.text('Card'));
    await settle(t);
    expect(find.text('Card').hitTestable(), findsOne);

    // Selling puts the keyboard away for good.
    await t.tap(find.byKey(complete));
    await settle(t);
    await t.tap(find.text('Close'));
    await settle(t);
    expect(searchFocus(t).hasFocus, isFalse);
    expect(t.takeException(), isNull);
  });

  testWidgets('the discount keeps its focus when the keyboard opens', (
    t,
  ) async {
    final s = testServices();
    await stock(t, s, name: 'Amoxil', barcode: '9501101530003');
    await pumpApp(t, prefs: en, services: s, size: phone);
    await t.enterText(find.byKey(search), 'Amoxil');
    await settle(t);
    await t.tap(find.textContaining('Amoxil').last);
    await settle(t);

    const discount = Key('discount');
    await t.tap(find.byKey(discount));
    await t.pump();
    await keyboard(t, 336);
    final editable = find.descendant(
      of: find.byKey(discount),
      matching: find.byType(EditableText),
    );
    expect(t.widget<EditableText>(editable).focusNode.hasFocus, isTrue);
    expect(find.byKey(discount).hitTestable(), findsOne);
    await t.enterText(find.byKey(discount), '1000');
    await keyboard(t, 0);
    expect(find.text('1000'), findsOne);
    expect(find.text('Card').hitTestable(), findsOne);

    // Closed with Back, the keyboard leaves the focus behind; it must not come
    // back after the receipt.
    await t.tap(find.byKey(complete));
    await settle(t);
    await t.tap(find.text('Close'));
    await settle(t);
    expect(t.testTextInput.isVisible, isFalse);
    expect(t.widget<EditableText>(editable).focusNode.hasFocus, isFalse);
  });

  testWidgets('a scanner on a phone stays ready after a sale', (t) async {
    final s = testServices();
    await stock(t, s, name: 'Amoxil', barcode: '9501101530003');
    await pumpApp(t, prefs: en, services: s, size: phone);
    await t.tap(find.byKey(search));
    await t.enterText(find.byKey(search), '9501101530003');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
    await t.tap(find.byKey(complete));
    await settle(t);
    await t.tap(find.text('Close'));
    await settle(t);
    expect(searchFocus(t).hasFocus, isTrue);
  });

  for (final (name, size, inset) in [
    ('a small phone', const Size(360, 640), 0.0),
    ('a small phone, typing', const Size(360, 640), 300.0),
    ('a phone on its side, typing', const Size(890, 411), 230.0),
  ]) {
    testWidgets('$name with large Arabic text has no overflow', (t) async {
      final s = testServices();
      await stock(t, s, name: 'Amoxil', barcode: '9501101530003');
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(t, prefs: const ThemePrefs(), services: s, size: size);
      expect(t.takeException(), isNull);
      await keyboard(t, inset);
      expect(t.takeException(), isNull);
      await t.enterText(find.byKey(search), '9501101530003');
      await t.testTextInput.receiveAction(TextInputAction.search);
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('line-qty-0')), findsOne);
    });
  }
}
