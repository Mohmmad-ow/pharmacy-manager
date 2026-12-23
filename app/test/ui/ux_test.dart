// Everyday comfort: work in progress survives a look at another page,
// removals can be undone, and the common pages are one tap away.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';
import 'm2_flow_test.dart' show en, settle, stock;

const code = '9501101530003';
const search = Key('sell-search');
const qty = Key('line-qty-0');
const pc = Size(1366, 768);
const phone = Size(411, 890);

Future<void> scan(WidgetTester t) async {
  await t.enterText(find.byKey(search), code);
  await t.testTextInput.receiveAction(TextInputAction.search);
  await settle(t);
}

Future<void> open(WidgetTester t, String page) async {
  await t.tap(find.text(page).first);
  await settle(t);
}

Future<void> sellScreen(WidgetTester t, {Size size = pc}) async {
  final s = testServices();
  await stock(t, s, name: 'Amoxil', barcode: code);
  await pumpApp(t, prefs: en, services: s, size: size);
  await scan(t);
  expect(find.byKey(qty), findsOne);
}

void main() {
  testWidgets('the cart survives a look at another page', (t) async {
    await sellScreen(t);
    await open(t, 'Medicines & stock');
    expect(find.byKey(qty), findsNothing);
    // A shortcut of the hidden counter does nothing here.
    await t.sendKeyEvent(LogicalKeyboardKey.f9);
    await settle(t);
    expect(find.text('Close'), findsNothing);

    await open(t, 'Sell');
    expect(find.byKey(qty), findsOne);
    // Ready for the scanner again.
    expect(t.widget<TextField>(find.byKey(search)).focusNode!.hasFocus, isTrue);
  });

  testWidgets('a half-typed invoice survives too', (t) async {
    await pumpApp(t, prefs: en, size: pc);
    await open(t, 'Receive stock');
    await t.enterText(find.widgetWithText(TextField, 'Invoice no.'), 'INV-9');
    await open(t, 'Expiry list');
    expect(find.text('INV-9'), findsNothing);
    await open(t, 'Receive stock');
    expect(find.text('INV-9'), findsOne);
  });

  testWidgets('removing a line and clearing the cart can be undone', (t) async {
    await sellScreen(t);
    await t.tap(find.byIcon(Icons.delete_outline));
    await settle(t);
    expect(find.byKey(qty), findsNothing);
    await t.tap(find.byKey(const Key('cart-undo')));
    await settle(t);
    expect(find.byKey(qty), findsOne);

    await t.tap(find.text('Clear'));
    await settle(t);
    expect(find.byKey(qty), findsNothing);
    await t.tap(find.byKey(const Key('cart-undo')));
    await settle(t);
    expect(find.byKey(qty), findsOne);
    expect(find.byKey(const Key('cart-undo')), findsNothing);
  });

  testWidgets('the quantity can be typed', (t) async {
    await sellScreen(t);
    await t.tap(find.byKey(qty));
    await settle(t);
    await t.enterText(find.byKey(const Key('number-input')), '3');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(t.widget<Text>(find.byKey(qty)).data, '3');
  });

  testWidgets('F2 goes to the search box and F9 completes the sale', (t) async {
    await sellScreen(t);
    FocusManager.instance.primaryFocus?.unfocus();
    await settle(t);
    await t.sendKeyEvent(LogicalKeyboardKey.f2);
    await settle(t);
    expect(t.widget<TextField>(find.byKey(search)).focusNode!.hasFocus, isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.f9);
    await settle(t);
    expect(find.text('Close'), findsOne);
  });

  testWidgets('a phone reaches the common pages from the bottom bar', (
    t,
  ) async {
    await sellScreen(t, size: phone);
    final bar = find.byKey(const Key('bottom-bar'));
    Finder tab(String s) => find.descendant(of: bar, matching: find.text(s));
    await t.tap(tab('Stock'));
    await settle(t);
    expect(find.textContaining('Amoxil'), findsWidgets);
    // One button offers both ways to add.
    await t.tap(find.byKey(const Key('add')));
    await settle(t);
    expect(find.byKey(const Key('add-quick')), findsOne);
    await t.tap(find.byKey(const Key('add-full')));
    await settle(t);
    await t.pageBack();
    await settle(t);

    await t.tap(tab('More'));
    await settle(t);
    await open(t, 'Expiry list');
    expect(t.widget<NavigationBar>(bar).selectedIndex, 4);
    await t.tap(tab('Sell'));
    await settle(t);
    expect(find.byKey(qty), findsOne);
    expect(t.takeException(), isNull);
  });

  testWidgets('Today points at what needs attention', (t) async {
    final s = testServices();
    await stock(t, s, name: 'Amoxil', barcode: code, boxes: 0, minStock: 20);
    await pumpApp(t, prefs: en, services: s, size: phone);
    await t.tap(
      find.descendant(
        of: find.byKey(const Key('bottom-bar')),
        matching: find.text('Today'),
      ),
    );
    await settle(t);
    expect(find.text('Needs attention'), findsOne);
    expect(find.byKey(const Key('today-close')), findsOne);
    final warning = find.byKey(const Key('today-reorder'));
    expect(
      find.descendant(
        of: warning,
        matching: find.text('1 medicine is low or out of stock'),
      ),
      findsOne,
    );
    await t.ensureVisible(warning);
    await t.tap(warning);
    await settle(t);
    expect(find.text('Send order'), findsOne);
  });
}
