// M3: suppliers, customers, the daily close, quick add and roles, driven
// through the screens.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/domain/accounts/accounts.dart';
import 'package:pharmacy_manager/domain/money/money.dart';
import 'package:pharmacy_manager/domain/stock/movement.dart';
import 'package:pharmacy_manager/domain/users/users.dart';

import '../support/test_app.dart';
import 'm2_flow_test.dart' show en, settle, stock;

Future<void> go(WidgetTester t, String destination) async {
  await t.tap(find.text(destination).first);
  await settle(t);
}

void main() {
  testWidgets('pay a supplier from the accounts screen', (t) async {
    final s = testServices();
    await stock(t, s, name: 'Amoxil', boxes: 10); // owes 35,000 to Dijla
    await pumpApp(t, prefs: en, services: s);
    await go(t, 'Accounts');

    expect(find.text('Dijla'), findsOneWidget);
    expect(find.text('IQD 35,000'), findsWidgets);
    await t.tap(find.text('Dijla'));
    await settle(t);
    expect(find.text('Invoice INV-Amoxil'), findsOneWidget);

    await t.tap(find.byKey(const Key('record-payment')));
    await settle(t);
    await t.enterText(find.byKey(const Key('payment-amount')), '15000');
    await t.tap(find.byKey(const Key('payment-save')));
    await settle(t);
    expect(find.text('Payment'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('party-balance')),
        matching: find.text('IQD 20,000'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a customer who owes gets the WhatsApp reminder', (t) async {
    final s = testServices();
    await t.runAsync(() async {
      final c = await s.accounts.saveParty(
        const PartyDraft(
          type: PartyType.customer,
          name: 'Abu Ali',
          phone: '07701234567',
          creditLimit: Iqd(1000),
        ),
        userId: ownerUserId,
      );
      // An opening balance on the account.
      await s.movements.append([
        NewMovement(
          kind: MovementKind.saleOnAccount,
          partyType: PartyType.customer,
          partyId: c,
          amountIqd: 5000,
          refType: 'opening',
          refId: c,
          userId: ownerUserId,
        ),
      ]);
    });
    await pumpApp(t, prefs: en, services: s);
    await go(t, 'Accounts');
    await t.tap(find.byKey(const Key('tab-customers')));
    await settle(t);
    expect(find.text('Abu Ali'), findsOneWidget);
    expect(find.text('Over credit limit'), findsOneWidget);
    await t.tap(find.text('Abu Ali'));
    await settle(t);
    expect(find.byKey(const Key('whatsapp-reminder')), findsOneWidget);
  });

  testWidgets('add an expense and close the day', (t) async {
    final s = testServices();
    await stock(t, s, name: 'Amoxil');
    await pumpApp(t, prefs: en, services: s);

    // Sell one box for cash at the counter.
    await t.enterText(find.byKey(const Key('sell-search')), 'Amoxil');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
    await t.tap(find.byKey(const Key('complete-sale')));
    await settle(t);
    await t.tap(find.text('Close'));
    await settle(t);

    await go(t, 'Expenses & close');
    expect(
      t.widget<Text>(find.byKey(const Key('expected-cash'))).data,
      'IQD 5,000',
    );

    await t.tap(find.byKey(const Key('add-expense')));
    await settle(t);
    await t.enterText(find.byKey(const Key('expense-amount')), '1000');
    await t.tap(find.byKey(const Key('expense-save')));
    await settle(t);
    expect(find.text('Generator'), findsOneWidget);
    expect(
      t.widget<Text>(find.byKey(const Key('expected-cash'))).data,
      'IQD 4,000',
    );
    // Owner sees profit: 5,000 − 3,500 cost − 1,000 expense.
    expect(t.widget<Text>(find.byKey(const Key('net-profit'))).data, 'IQD 500');

    await t.enterText(find.byKey(const Key('counted-cash')), '3750');
    await t.tap(find.byKey(const Key('close-day')));
    await settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Close the day').last);
    await settle(t);
    expect(find.text('Day closed'), findsWidgets);
    expect(
      t.widget<Text>(find.byKey(const Key('close-difference'))).data,
      '-IQD 250',
    );
  });

  testWidgets('an unknown barcode at the counter is added and sold', (t) async {
    final s = testServices();
    await pumpApp(t, prefs: en, services: s);

    await t.enterText(find.byKey(const Key('sell-search')), '6291100000029');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
    expect(find.text('Barcode 6291100000029 is not in the list'), findsOne);
    await t.tap(find.byKey(const Key('code-add')));
    await settle(t);
    // The barcode is already filled in.
    expect(
      t
          .widget<TextField>(find.byKey(const Key('quick-barcode')))
          .controller!
          .text,
      '6291100000029',
    );
    await t.enterText(find.byKey(const Key('quick-name')), 'Panadol');
    await t.enterText(find.byKey(const Key('quick-price')), '3000');
    await t.enterText(find.byKey(const Key('quick-packs')), '4');
    await t.pump();

    // Packs on hand need an expiry.
    await t.tap(find.byKey(const Key('quick-save')));
    await settle(t);
    expect(
      find.text('Choose the expiry date of the packs on hand'),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('quick-expiry')));
    await settle(t);
    await t.tap(find.text('OK'));
    await settle(t);
    await t.tap(find.byKey(const Key('quick-save')));
    await settle(t);

    // It goes straight into the cart and sells. Let the "added" message
    // clear first; it floats over the cart's button.
    expect(find.text('IQD 3,000'), findsWidgets);
    await t.pump(const Duration(seconds: 5));
    await settle(t);
    await t.tap(find.byKey(const Key('complete-sale')));
    await settle(t);
    await t.tap(find.text('Close'));
    await settle(t);
    late int needs;
    late int left;
    await t.runAsync(() async {
      needs = await s.catalogue.watchNeedsDetailsCount().first;
      final m = await s.sales.findByBarcode('6291100000029', today: s.today);
      left = m!.stock.base;
    });
    expect(left, 3);
    expect(needs, 1);
    await go(t, 'Today');
    expect(find.text('1 medicine needs details'), findsOneWidget);
  });

  testWidgets('quick add without stock offers alternatives', (t) async {
    final s = testServices();
    await pumpApp(t, prefs: en, services: s);
    await t.enterText(find.byKey(const Key('sell-search')), '6291100000012');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await settle(t);
    await t.tap(find.byKey(const Key('code-add')));
    await settle(t);
    await t.enterText(find.byKey(const Key('quick-name')), 'Fevadol');
    await t.enterText(find.byKey(const Key('quick-price')), '2000');
    await t.tap(find.byKey(const Key('quick-save')));
    await settle(t);
    expect(find.text('No alternative in stock'), findsOneWidget);
  });

  testWidgets('roles: switch on, then the app asks who is working', (t) async {
    final s = testServices();
    await pumpApp(t, prefs: en, services: s);
    await go(t, 'Settings');
    await t.tap(find.byKey(const Key('enable-roles')));
    await settle(t);
    await t.enterText(find.byKey(const Key('user-name')), 'Sara');
    await t.enterText(find.byKey(const Key('user-pin')), '1234');
    await t.enterText(find.byKey(const Key('user-pin2')), '1234');
    await t.tap(find.byKey(const Key('user-save')));
    await settle(t);
    await settle(t);
    expect(s.user.name, 'Sara');
    expect(find.byKey(const Key('switch-user')), findsOneWidget);

    // Switch user: the lock screen asks for the PIN.
    await t.tap(find.byKey(const Key('switch-user')));
    await settle(t);
    expect(find.text('Who is working?'), findsOneWidget);
    await settle(t);
    await t.enterText(find.byKey(const Key('pin-input')), '9999');
    await t.tap(find.byKey(const Key('sign-in')));
    await settle(t);
    expect(find.text('Wrong PIN'), findsOneWidget);
    await t.enterText(find.byKey(const Key('pin-input')), '1234');
    await t.tap(find.byKey(const Key('sign-in')));
    await settle(t);
    expect(find.text('Who is working?'), findsNothing);
  });
}
