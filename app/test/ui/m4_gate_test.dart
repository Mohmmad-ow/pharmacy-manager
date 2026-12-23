import 'dart:convert';
import 'dart:io';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pharmacy_manager/security/crockford.dart';
import 'package:pharmacy_manager/security/key_slots.dart';
import 'package:pharmacy_manager/security/public_keys.dart';
import 'package:pharmacy_manager/security/vault.dart';
import 'package:pharmacy_manager/ui/gate/app_gate.dart';
import 'package:pharmacy_manager/ui/scan/code_scanner.dart';
import 'package:pharmacy_manager/ui/theme/app_theme.dart';
import 'package:pharmacy_manager/ui/theme/prefs_store.dart';

import '../support/fake_scanner.dart';

// RFC 8032 test key 1: a test key only.
const _seed =
    '9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60';
const _pub = 'd75a980182b10ab7d54bfed3c964073a0ee172f3daa62325af021a68f707511a';

List<int> _cborText(String s) {
  final b = utf8.encode(s);
  return [..._head(3, b.length), ...b];
}

List<int> _head(int major, int n) => n < 24
    ? [major << 5 | n]
    : n < 256
    ? [major << 5 | 24, n]
    : [major << 5 | 26, n >> 24 & 255, n >> 16 & 255, n >> 8 & 255, n & 255];

/// Signs an activation code for [device] the way the Go tool does.
Future<String> _issue(String device) async {
  final body = <int>[
    0xa8,
    ..._cborText('v'),
    1,
    ..._cborText('d'),
    ..._head(2, 10),
    ...crockfordDecode(device),
    ..._cborText('p'),
    ..._head(2, 16),
    ...List.filled(16, 7),
    ..._cborText('n'),
    ..._cborText('Al-Noor'),
    ..._cborText('e'),
    ..._cborText('offline'),
    ..._cborText('m'),
    1,
    ..._cborText('s'),
    ..._head(0, 20271231),
    ..._cborText('i'),
    ..._head(0, 20261221),
  ];
  final kp = await Ed25519().newKeyPairFromSeed(hexBytes(_seed));
  final sig = await Ed25519().sign(body, keyPair: kp);
  return groupCode(crockfordEncode([...body, ...sig.bytes]), 5);
}

void main() {
  late Directory dir;
  late Vault vault;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('gate');
    vault = Vault(
      dir,
      fingerprint: () async => 'test-machine',
      signingPublicKey: hexBytes(_pub),
      kdf: KdfParams.fast,
    );
  });

  tearDown(() async {
    try {
      await dir.delete(recursive: true);
    } on FileSystemException {
      // Windows may hold the database file a moment longer.
    }
  });

  /// Lets real file and crypto work finish between frames.
  Future<void> idle(WidgetTester t, [int rounds = 6]) async {
    for (var i = 0; i < rounds; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets('activation: device code, a code for another device, '
      'then the setup choice', (t) async {
    final camera = useFakeScanner();
    t.view.physicalSize = const Size(1400, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    // Read the device identity on the real clock first; file work started
    // inside the test's fake time does not finish on its own.
    await t.runAsync(vault.identity);
    await t.pumpWidget(
      AppGate(
        vault: vault,
        prefs: PrefsStore(File('${dir.path}/prefs.json')),
        initialPrefs: const ThemePrefs(locale: Locale('en')),
      ),
    );
    await idle(t);
    expect(find.text('Activate Pharmacy Manager'), findsOneWidget);
    final device = (t.widget<SelectableText>(
      find.byKey(const Key('gate-code')),
    )).data!;
    late String good;
    late String other;
    await t.runAsync(() async {
      good = await _issue(device);
      other = await _issue('ABCD-EFGH-JKMN-PQRS');
    });
    expect(device, matches(RegExp(r'^\w{4}-\w{4}-\w{4}-\w{4}$')));

    await t.enterText(find.byKey(const Key('activation-code')), 'hello');
    await t.tap(find.byKey(const Key('activate')));
    await idle(t);
    expect(find.text('This does not look like an activation code.'), findsOne);

    // Scanning the QR code fills the field and activates in one step.
    camera.next = other;
    await t.tap(find.byKey(const Key('activation-camera')));
    await idle(t);
    expect(find.textContaining('made for another device'), findsOneWidget);
    expect(camera.targets, [ScanTarget.activation]);

    await t.enterText(find.byKey(const Key('activation-code')), good);
    await t.tap(find.byKey(const Key('activate')));
    // Real key and file work: how long it takes depends on the machine.
    final welcome = find.text('Welcome, Al-Noor');
    for (var i = 0; i < 10 && welcome.evaluate().isEmpty; i++) {
      await idle(t, 40);
    }
    expect(welcome, findsOneWidget);
    expect(find.byKey(const Key('setup-new')), findsOneWidget);
    expect(find.byKey(const Key('setup-restore')), findsOneWidget);

    // Setup checks the PIN before anything is written.
    await t.tap(find.byKey(const Key('setup-new')));
    await t.pump();
    await t.enterText(find.byKey(const Key('setup-pin')), '1234');
    await t.enterText(find.byKey(const Key('setup-pin2')), '1234');
    await t.tap(find.byKey(const Key('setup-next')));
    await t.pump();
    expect(find.text('The PIN must be 6 to 8 digits'), findsOneWidget);
    await t.enterText(find.byKey(const Key('setup-pin')), '246810');
    await t.enterText(find.byKey(const Key('setup-pin2')), '246811');
    await t.tap(find.byKey(const Key('setup-next')));
    await t.pump();
    expect(find.text('The two PINs are not the same'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
