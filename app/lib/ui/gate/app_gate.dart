import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../../bootstrap.dart';
import '../../data/backup/backup_service.dart';
import '../../data/backup/restore.dart';
import '../../data/db/app_database.dart' hide KeySlot;
import '../../data/db/connection.dart';
import '../../security/activation.dart';
import '../../security/key_slots.dart';
import '../../security/vault.dart';
import '../app.dart';
import '../common/appearance_controls.dart';
import '../common/common.dart';
import '../common/pharmacy_logo.dart';
import '../l10n/app_localizations.dart';
import '../printing/printer_settings_card.dart';
import '../scan/code_scanner.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';
import '../theme/prefs_store.dart';
import 'gate_widgets.dart';
import 'recovery_sheet.dart';

/// Lets screens inside the app lock it again or restart the start-up
/// (after a restore).
class GateScope extends InheritedWidget {
  const GateScope({super.key, required this.lock, required super.child});

  /// Closes the database and shows the unlock screen; with [restore] the
  /// restore screen opens straight away.
  final Future<void> Function({bool restore}) lock;

  static GateScope? maybeOf(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<GateScope>();

  @override
  bool updateShouldNotify(GateScope old) => false;
}

/// The start of the app: activate, set up or restore, unlock, then the app
/// itself (docs/security).
class AppGate extends StatefulWidget {
  const AppGate({
    super.key,
    required this.vault,
    required this.prefs,
    this.initialPrefs = const ThemePrefs(),
  });

  final Vault vault;
  final PrefsStore prefs;
  final ThemePrefs initialPrefs;

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  late ThemePrefs _prefs = widget.initialPrefs;
  VaultStage? _stage;
  AppServices? _services;
  Licence? _licence;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final stage = await widget.vault.stage();
    final licence = await widget.vault.licence();
    if (mounted) {
      setState(() {
        _stage = stage;
        _licence = licence;
      });
    }
  }

  void _setPrefs(ThemePrefs p) {
    setState(() => _prefs = p);
    widget.prefs.write(p);
  }

  Future<void> _open(Uint8List key) async {
    final s = await openAppServices(widget.vault, key);
    if (mounted) setState(() => _services = s);
  }

  Future<void> _openDemo() async {
    final s = await openDemoServices(
      Directory('${widget.vault.dir.path}${Platform.pathSeparator}demo'),
    );
    if (mounted) setState(() => _services = s);
  }

  bool _restoreNext = false;

  Future<void> _lock({bool restore = false}) async {
    final s = _services;
    setState(() {
      _services = null;
      _restoreNext = restore;
    });
    await s?.database.close();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final s = _services;
    if (s != null) {
      return GateScope(
        lock: _lock,
        child: PharmacyApp(
          key: ValueKey(s),
          services: s,
          initialPrefs: _prefs,
          onPrefsChanged: _setPrefs,
        ),
      );
    }
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: _prefs.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      themeMode: _prefs.mode,
      theme: buildTheme(_prefs, Brightness.light),
      darkTheme: buildTheme(_prefs, Brightness.dark),
      home: switch (_stage) {
        null => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        VaultStage.activate => ActivationScreen(
          vault: widget.vault,
          onActivated: _refresh,
          onDemo: _openDemo,
          prefs: _prefs,
          onPrefs: _setPrefs,
        ),
        VaultStage.setup || VaultStage.secureExisting => SetupScreen(
          vault: widget.vault,
          licence: _licence!,
          secureExisting: _stage == VaultStage.secureExisting,
          onDone: _open,
          prefs: _prefs,
          onPrefs: _setPrefs,
        ),
        VaultStage.locked => UnlockScreen(
          vault: widget.vault,
          pharmacyName: _licence?.pharmacyName ?? '',
          onOpen: _open,
          startWithRestore: _restoreNext,
        ),
      },
    );
  }
}

// ------------------------------------------------------------- activation

class ActivationScreen extends StatefulWidget {
  const ActivationScreen({
    super.key,
    required this.vault,
    required this.onActivated,
    required this.onDemo,
    required this.prefs,
    required this.onPrefs,
  });

  final Vault vault;
  final VoidCallback onActivated;
  final VoidCallback onDemo;
  final ThemePrefs prefs;
  final ValueChanged<ThemePrefs> onPrefs;

  @override
  State<ActivationScreen> createState() => _ActivationScreenState();
}

class _ActivationScreenState extends State<ActivationScreen> {
  final _code = TextEditingController();
  String? _device;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.vault.identity().then((id) {
      if (mounted) setState(() => _device = id.code);
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.vault.activate(_code.text);
      widget.onActivated();
    } on ActivationException catch (e) {
      setState(() {
        _busy = false;
        _error = switch (e.problem) {
          ActivationProblem.otherDevice => l.activationOtherDevice,
          ActivationProblem.badSignature => l.activationBadCode,
          ActivationProblem.unreadable => l.activationUnreadable,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final ar = widget.prefs.locale.languageCode == 'ar';
    return GateFrame(
      title: l.activationTitle,
      icon: Icons.verified_outlined,
      actions: [
        TextButton(
          onPressed: () => widget.onPrefs(
            widget.prefs.copyWith(locale: Locale(ar ? 'en' : 'ar')),
          ),
          child: Text(ar ? 'English' : 'العربية'),
        ),
        TextButton(
          key: const Key('try-demo'),
          onPressed: widget.onDemo,
          child: Text(l.tryDemo),
        ),
        FilledButton(
          key: const Key('activate'),
          onPressed: _busy ? null : _activate,
          child: Text(l.activate),
        ),
      ],
      children: [
        Hint(l.activationHint),
        if (_device == null)
          const Center(child: CircularProgressIndicator())
        else
          CodeBlock(code: _device!),
        const SizedBox(height: 12),
        TextField(
          key: const Key('activation-code'),
          controller: _code,
          minLines: 2,
          maxLines: 5,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(
            labelText: l.activationCode,
            helperText: l.activationCodeHint,
            suffixIcon: ScanButton.suffix(
              key: const Key('activation-camera'),
              target: ScanTarget.activation,
              onCode: (v) {
                _code.text = v;
                if (!_busy) _activate();
              },
            ),
          ),
        ),
        ErrorLine(_error),
      ],
    );
  }
}

// ------------------------------------------------------------------ setup

/// First run after activation (F02): a new pharmacy, or a restore. Also
/// protects a database from before key slots with a PIN.
class SetupScreen extends StatefulWidget {
  const SetupScreen({
    super.key,
    required this.vault,
    required this.licence,
    required this.onDone,
    required this.prefs,
    required this.onPrefs,
    this.secureExisting = false,
  });

  final Vault vault;
  final Licence licence;
  final bool secureExisting;
  final Future<void> Function(Uint8List key) onDone;
  final ThemePrefs prefs;
  final ValueChanged<ThemePrefs> onPrefs;

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  // 0: choose, 1: name, logo and PIN, 2: backup password, 3: printer.
  late int _step = widget.secureExisting ? 1 : 0;
  bool _restore = false;
  late final _name = TextEditingController(text: widget.licence.pharmacyName);
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  Uint8List? _logo;
  bool _wrote = false;
  bool _busy = false;

  /// Open from the moment the keys exist until the app takes over.
  AppServices? _services;
  Uint8List? _key;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _pin, _pin2, _pw, _pw2]) {
      c.dispose();
    }
    _services?.database.close();
    super.dispose();
  }

  void _next() {
    final l = context.l10n;
    String? e;
    if (_name.text.trim().isEmpty) e = l.pharmacyNameRequired;
    if (!validOwnerPin(_pin.text)) e = l.ownerPinRule;
    if (_pin.text != _pin2.text) e = l.pinMismatch;
    setState(() {
      _error = e;
      if (e == null) _step = 2;
    });
  }

  Future<void> _finish() async {
    final l = context.l10n;
    if (!validBackupPassword(_pw.text)) {
      setState(() => _error = l.backupPasswordRule);
      return;
    }
    if (_pw.text != _pw2.text) {
      setState(() => _error = l.passwordMismatch);
      return;
    }
    if (!_wrote) {
      setState(() => _error = l.backupPasswordWriteDown);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final v = widget.vault;
    final key = await v.legacyKey() ?? newDataKey();
    await v.createKeys(key, pin: _pin.text, backupPassword: _pw.text);
    final s = await openAppServices(v, key);
    await s.settings.write('pharmacy_name', _name.text.trim());
    if (_logo != null) await s.savePharmacyLogo(_logo);
    if (await v.legacyKeyFile.exists()) await v.legacyKeyFile.delete();
    if (!mounted) {
      await s.database.close();
      return;
    }
    // Everything is saved by now; the printer step can be skipped.
    setState(() {
      _services = s;
      _key = key;
      _busy = false;
      _step = 3;
    });
  }

  Future<void> _openApp() async {
    final s = _services;
    if (s == null) return;
    setState(() => _busy = true);
    _services = null;
    await s.database.close();
    await widget.onDone(_key!);
  }

  Future<void> _saveSheet() async {
    final l = context.l10n;
    final code = (await widget.vault.identity()).code;
    if (!mounted) return;
    final ok = await saveRecoverySheet(
      context,
      pharmacyName: _name.text.trim(),
      deviceCode: code,
    );
    if (ok && mounted) context.toast(l.saved);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (_restore) {
      return RestoreFlow(
        vault: widget.vault,
        onCancel: () => setState(() => _restore = false),
        onDone: widget.onDone,
      );
    }
    return switch (_step) {
      0 => GateFrame(
        title: l.setupTitle(widget.licence.pharmacyName),
        children: [
          Hint(l.setupChoose),
          FilledButton.icon(
            key: const Key('setup-new'),
            onPressed: () => setState(() => _step = 1),
            icon: const Icon(Icons.add_business_outlined),
            label: Text(l.setupNew),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('setup-restore'),
            onPressed: () => setState(() => _restore = true),
            icon: const Icon(Icons.restore),
            label: Text(l.setupRestore),
          ),
          const Divider(height: 32),
          AppearanceControls(prefs: widget.prefs, onChanged: widget.onPrefs),
        ],
      ),
      1 => GateFrame(
        title: widget.secureExisting
            ? l.secureExistingTitle
            : l.setupOwnerTitle,
        icon: Icons.pin_outlined,
        actions: [
          FilledButton(
            key: const Key('setup-next'),
            onPressed: _next,
            child: Text(l.next),
          ),
        ],
        children: [
          Hint(widget.secureExisting ? l.secureExistingHint : l.ownerPinHint),
          TextField(
            key: const Key('setup-name'),
            controller: _name,
            decoration: InputDecoration(labelText: l.pharmacyName),
          ),
          const SizedBox(height: 12),
          LogoField(logo: _logo, onChanged: (v) => setState(() => _logo = v)),
          const SizedBox(height: 16),
          SecretField(
            key: const Key('setup-pin'),
            controller: _pin,
            label: l.ownerPin,
            digits: true,
          ),
          SecretField(
            key: const Key('setup-pin2'),
            controller: _pin2,
            label: l.pinAgain,
            digits: true,
          ),
          ErrorLine(_error),
        ],
      ),
      3 => PrinterStep(services: _services, busy: _busy, onOpen: _openApp),
      _ => GateFrame(
        title: l.backupPasswordTitle,
        icon: Icons.key_outlined,
        actions: [
          TextButton(
            onPressed: _busy ? null : () => setState(() => _step = 1),
            child: Text(l.back),
          ),
          FilledButton(
            key: const Key('setup-finish'),
            onPressed: _busy ? null : _finish,
            child: Text(_busy ? l.working : l.finishSetup),
          ),
        ],
        children: [
          Hint(l.backupPasswordHint),
          SecretField(
            key: const Key('setup-pw'),
            controller: _pw,
            label: l.backupPassword,
          ),
          SecretField(
            key: const Key('setup-pw2'),
            controller: _pw2,
            label: l.passwordAgain,
          ),
          Hint(l.recoverySheetHint),
          OutlinedButton.icon(
            key: const Key('setup-sheet'),
            onPressed: _busy ? null : _saveSheet,
            icon: const Icon(Icons.description_outlined),
            label: Text(l.recoverySheetSave),
          ),
          const SizedBox(height: 12),
          Hint(l.masterKeyNotice),
          CheckboxListTile(
            key: const Key('setup-wrote'),
            value: _wrote,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l.backupPasswordWrote),
            onChanged: (v) => setState(() => _wrote = v ?? false),
          ),
          ErrorLine(_error),
        ],
      ),
    };
  }
}

/// The last setup step: try the receipt printer, or skip it.
class PrinterStep extends StatelessWidget {
  const PrinterStep({
    super.key,
    required this.services,
    required this.onOpen,
    this.busy = false,
  });

  /// Null once the app is taking over.
  final AppServices? services;
  final VoidCallback onOpen;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = services;
    return GateFrame(
      title: l.setupPrinterTitle,
      icon: Icons.print_outlined,
      actions: [
        FilledButton(
          key: const Key('setup-open'),
          onPressed: busy ? null : onOpen,
          child: Text(busy ? l.working : l.openApp),
        ),
      ],
      children: [
        Hint(l.setupPrinterHint),
        if (s != null)
          ServicesScope(services: s, child: const PrinterSettingsCard()),
      ],
    );
  }
}

// ---------------------------------------------------------------- restore

/// Restore from a backup file (F16), at setup or from Settings.
class RestoreFlow extends StatefulWidget {
  const RestoreFlow({
    super.key,
    required this.vault,
    required this.onDone,
    required this.onCancel,
    this.userId = 'owner',
  });

  final Vault vault;
  final Future<void> Function(Uint8List key) onDone;
  final VoidCallback onCancel;
  final String userId;

  @override
  State<RestoreFlow> createState() => _RestoreFlowState();
}

class _RestoreFlowState extends State<RestoreFlow> {
  File? _file;
  BackupHeader? _header;
  bool _useRecovery = false;
  final _secret = TextEditingController();
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_secret, _pin, _pin2, _pw, _pw2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pick() async {
    final l = context.l10n;
    final x = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(label: l.backupFile, extensions: const ['phbk']),
      ],
    );
    if (x == null) return;
    await pickFile(File(x.path));
  }

  /// Also the way tests choose a file.
  Future<void> pickFile(File f) async {
    final l = context.l10n;
    try {
      final h = await Restorer(widget.vault).inspect(f);
      setState(() {
        _file = f;
        _header = h;
        _error = null;
      });
    } on RestoreException catch (e) {
      setState(
        () => _error = e.problem == RestoreProblem.newerApp
            ? l.restoreNewerApp
            : l.restoreDamaged,
      );
    }
  }

  Future<void> _run() async {
    final l = context.l10n;
    String? e;
    if (!validOwnerPin(_pin.text)) e = l.ownerPinRule;
    if (_pin.text != _pin2.text) e = l.pinMismatch;
    if (_useRecovery) {
      if (!validBackupPassword(_pw.text)) e = l.backupPasswordRule;
      if (_pw.text != _pw2.text) e = l.passwordMismatch;
    }
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = Restorer(widget.vault);
    try {
      final Uint8List key;
      if (_useRecovery) {
        try {
          key = parseRecoveryKey(_secret.text);
        } on FormatException {
          throw RestoreException(RestoreProblem.wrongPassword);
        }
      } else {
        key = await r.keyFromPassword(_header!, _secret.text);
      }
      await r.restore(
        _file!,
        _header!,
        key,
        pin: _pin.text,
        backupPassword: _useRecovery ? _pw.text : null,
        userId: widget.userId,
      );
      await widget.onDone(key);
    } on RestoreException catch (x) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (x.problem) {
          RestoreProblem.wrongPassword =>
            _useRecovery ? l.recoveryKeyWrong : l.backupPasswordWrong,
          RestoreProblem.noPasswordSlot => l.restoreNeedsRecovery,
          RestoreProblem.newerApp => l.restoreNewerApp,
          _ => l.restoreDamaged,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final h = _header;
    return GateFrame(
      title: l.restoreTitle,
      icon: Icons.restore,
      actions: [
        TextButton(
          onPressed: _busy ? null : widget.onCancel,
          child: Text(l.cancel),
        ),
        if (h != null)
          FilledButton(
            key: const Key('restore-run'),
            onPressed: _busy ? null : _run,
            child: Text(_busy ? l.working : l.restoreNow),
          ),
      ],
      children: [
        Hint(l.restoreHint),
        OutlinedButton.icon(
          key: const Key('restore-pick'),
          onPressed: _busy ? null : _pick,
          icon: const Icon(Icons.folder_open),
          label: Text(_file == null ? l.chooseBackupFile : l.chooseAnother),
        ),
        if (h != null) ...[
          const SizedBox(height: 8),
          Text(
            l.backupMadeOn(
              context.fmt.date(h.createdAt),
              '${h.createdAt.toLocal().hour.toString().padLeft(2, '0')}:'
              '${h.createdAt.toLocal().minute.toString().padLeft(2, '0')}',
            ),
            key: const Key('restore-info'),
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            key: const Key('restore-use-recovery'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.useRecoveryKey),
            value: _useRecovery,
            onChanged: (v) => setState(() => _useRecovery = v),
          ),
          SecretField(
            key: const Key('restore-secret'),
            controller: _secret,
            label: _useRecovery ? l.recoveryKey : l.backupPassword,
          ),
          Hint(l.restoreNewPin),
          SecretField(
            key: const Key('restore-pin'),
            controller: _pin,
            label: l.ownerPin,
            digits: true,
          ),
          SecretField(
            key: const Key('restore-pin2'),
            controller: _pin2,
            label: l.pinAgain,
            digits: true,
          ),
          if (_useRecovery) ...[
            Hint(l.recoveryNewPassword),
            SecretField(
              key: const Key('restore-pw'),
              controller: _pw,
              label: l.backupPassword,
            ),
            SecretField(
              key: const Key('restore-pw2'),
              controller: _pw2,
              label: l.passwordAgain,
            ),
          ],
        ],
        ErrorLine(_error),
      ],
    );
  }
}

// ----------------------------------------------------------------- unlock

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({
    super.key,
    required this.vault,
    required this.pharmacyName,
    required this.onOpen,
    this.startWithRestore = false,
  });

  final Vault vault;
  final String pharmacyName;
  final Future<void> Function(Uint8List key) onOpen;
  final bool startWithRestore;

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  final _pin = TextEditingController();
  String? _error;
  bool _busy = false;
  int _failures = 0;
  bool _recovering = false;
  late bool _restoring = widget.startWithRestore;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  Future<void> _unlock() async {
    final l = context.l10n;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final key = await widget.vault.unlock(_pin.text);
      await widget.onOpen(key);
    } on SlotOpenException {
      _failures++;
      _pin.clear();
      // Slow down guessing after five wrong PINs.
      if (_failures >= 5) {
        setState(() => _error = l.pinWaitBeforeRetry);
        await Future<void>.delayed(const Duration(seconds: 30));
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _error = l.pinWrong;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (_restoring) {
      return RestoreFlow(
        vault: widget.vault,
        onCancel: () => setState(() => _restoring = false),
        onDone: widget.onOpen,
      );
    }
    if (_recovering) {
      return RecoveryScreen(
        vault: widget.vault,
        onCancel: () => setState(() => _recovering = false),
        onOpen: widget.onOpen,
      );
    }
    return GateFrame(
      title: widget.pharmacyName.isEmpty ? l.appTitle : widget.pharmacyName,
      icon: Icons.lock_outline,
      actions: [
        TextButton(
          key: const Key('unlock-restore'),
          onPressed: _busy ? null : () => setState(() => _restoring = true),
          child: Text(l.restoreFromBackup),
        ),
        TextButton(
          key: const Key('forgot-pin'),
          onPressed: _busy ? null : () => setState(() => _recovering = true),
          child: Text(l.forgotPin),
        ),
        FilledButton(
          key: const Key('unlock'),
          onPressed: _busy ? null : _unlock,
          child: Text(l.unlock),
        ),
      ],
      children: [
        Hint(l.unlockHint),
        SecretField(
          key: const Key('unlock-pin'),
          controller: _pin,
          label: l.ownerPin,
          digits: true,
          autofocus: true,
          onSubmitted: (_) => _busy ? null : _unlock(),
        ),
        ErrorLine(_error),
      ],
    );
  }
}

/// Forgotten PIN (docs/security/encryption.md): the owner sends the
/// recovery request, Mohammed's tool returns a recovery key, and the data
/// gets a new key and a new PIN.
class RecoveryScreen extends StatefulWidget {
  const RecoveryScreen({
    super.key,
    required this.vault,
    required this.onCancel,
    required this.onOpen,
  });

  final Vault vault;
  final VoidCallback onCancel;
  final Future<void> Function(Uint8List key) onOpen;

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  String? _request;
  final _key = TextEditingController();
  final _pin = TextEditingController();
  final _pin2 = TextEditingController();
  final _pw = TextEditingController();
  final _pw2 = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.vault.keys().then((k) {
      if (mounted) {
        setState(() => _request = k.slot(SlotKind.master)?.recoveryRequest);
      }
    });
  }

  @override
  void dispose() {
    for (final c in [_key, _pin, _pin2, _pw, _pw2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _recover() async {
    final l = context.l10n;
    String? e;
    if (!validOwnerPin(_pin.text)) e = l.ownerPinRule;
    if (_pin.text != _pin2.text) e = l.pinMismatch;
    if (!validBackupPassword(_pw.text)) e = l.backupPasswordRule;
    if (_pw.text != _pw2.text) e = l.passwordMismatch;
    final Uint8List key;
    try {
      key = parseRecoveryKey(_key.text);
    } on FormatException {
      setState(() => _error = l.recoveryKeyWrong);
      return;
    }
    if (e != null) {
      setState(() => _error = e);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final v = widget.vault;
    final AppDatabase db;
    try {
      db = AppDatabase(openEncryptedDatabase(v.databaseFile, key));
      await db.customSelect('SELECT 1').get();
    } on Object {
      setState(() {
        _busy = false;
        _error = l.recoveryKeyWrong;
      });
      return;
    }
    final newKey = await rekeyDatabase(
      db,
      v,
      pin: _pin.text,
      backupPassword: _pw.text,
    );
    await db.close();
    await widget.onOpen(newKey);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return GateFrame(
      title: l.forgotPin,
      icon: Icons.support_agent,
      actions: [
        TextButton(
          onPressed: _busy ? null : widget.onCancel,
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('recover'),
          onPressed: _busy ? null : _recover,
          child: Text(_busy ? l.working : l.recoverData),
        ),
      ],
      children: [
        Hint(l.recoveryHint),
        if (_request != null) CodeBlock(code: _request!),
        const SizedBox(height: 12),
        TextField(
          key: const Key('recovery-key'),
          controller: _key,
          textDirection: TextDirection.ltr,
          decoration: InputDecoration(labelText: l.recoveryKey),
        ),
        const SizedBox(height: 12),
        SecretField(
          key: const Key('recovery-pin'),
          controller: _pin,
          label: l.newOwnerPin,
          digits: true,
        ),
        SecretField(
          key: const Key('recovery-pin2'),
          controller: _pin2,
          label: l.pinAgain,
          digits: true,
        ),
        SecretField(
          key: const Key('recovery-pw'),
          controller: _pw,
          label: l.backupPassword,
        ),
        SecretField(
          key: const Key('recovery-pw2'),
          controller: _pw2,
          label: l.passwordAgain,
        ),
        ErrorLine(_error),
      ],
    );
  }
}
