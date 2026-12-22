import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../security/key_slots.dart';
import '../common/common.dart';
import '../services_scope.dart';
import 'app_gate.dart';
import 'gate_widgets.dart';
import 'recovery_sheet.dart';

/// Setting key: when a backup copy last left the device (ISO time).
const backupExportedKey = 'backup_exported_at';

/// Settings card for the owner: PIN, backup password, lock and restore.
class SecurityCard extends StatelessWidget {
  const SecurityCard({super.key});

  Future<void> _change(BuildContext context, SlotKind kind) async {
    final s = context.services;
    final v = s.vault;
    final key = s.dataKey;
    if (v == null || key == null) return;
    final l = context.l10n;
    final pin = kind == SlotKind.ownerPin;
    final secret = await showDialog<String>(
      context: context,
      builder: (_) => _SecretDialog(pin: pin),
    );
    if (secret == null || !context.mounted) return;
    await v.changeSecret(kind, key, secret);
    if (context.mounted) context.toast(l.secretChanged);
  }

  Future<void> _restore(BuildContext context) async {
    final s = context.services;
    final v = s.vault;
    final gate = GateScope.maybeOf(context);
    if (v == null || gate == null) return;
    final l = context.l10n;
    final ok = await confirm(
      context,
      message: l.restoreReplaceWarning,
      confirmLabel: l.restoreNow,
    );
    if (!ok || !context.mounted) return;
    // The database is closed first; the restore screen then opens.
    await gate.lock(restore: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = context.services;
    if (s.vault == null) return const SizedBox.shrink();
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.shield_outlined),
            title: Text(l.securityTitle),
          ),
          ListTile(
            key: const Key('change-pin'),
            title: Text(l.changeOwnerPin),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _change(context, SlotKind.ownerPin),
          ),
          ListTile(
            key: const Key('change-backup-password'),
            title: Text(l.changeBackupPassword),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _change(context, SlotKind.backupPassword),
          ),
          ListTile(
            key: const Key('recovery-sheet'),
            title: Text(l.recoverySheet),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final code = (await s.vault!.identity()).code;
              final name = await s.pharmacyName();
              if (!context.mounted) return;
              final ok = await saveRecoverySheet(
                context,
                pharmacyName: name ?? l.pharmacyNameDefault,
                deviceCode: code,
              );
              if (ok && context.mounted) context.toast(l.saved);
            },
          ),
          ListTile(
            key: const Key('restore-backup'),
            title: Text(l.restoreFromBackup),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _restore(context),
          ),
          ListTile(
            key: const Key('lock-now'),
            title: Text(l.lockNow),
            trailing: const Icon(Icons.lock_outline),
            onTap: () => GateScope.maybeOf(context)?.lock(),
          ),
        ],
      ),
    );
  }
}

class _SecretDialog extends StatefulWidget {
  const _SecretDialog({required this.pin});
  final bool pin;
  @override
  State<_SecretDialog> createState() => _SecretDialogState();
}

class _SecretDialogState extends State<_SecretDialog> {
  final _a = TextEditingController();
  final _b = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _a.dispose();
    _b.dispose();
    super.dispose();
  }

  void _save() {
    final l = context.l10n;
    final ok = widget.pin
        ? validOwnerPin(_a.text)
        : validBackupPassword(_a.text);
    if (!ok) {
      setState(
        () => _error = widget.pin ? l.ownerPinRule : l.backupPasswordRule,
      );
    } else if (_a.text != _b.text) {
      setState(() => _error = widget.pin ? l.pinMismatch : l.passwordMismatch);
    } else {
      Navigator.pop(context, _a.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(widget.pin ? l.changeOwnerPin : l.changeBackupPassword),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SecretField(
              key: const Key('secret-new'),
              controller: _a,
              label: widget.pin ? l.newOwnerPin : l.backupPassword,
              digits: widget.pin,
              autofocus: true,
            ),
            SecretField(
              key: const Key('secret-again'),
              controller: _b,
              label: widget.pin ? l.pinAgain : l.passwordAgain,
              digits: widget.pin,
            ),
            ErrorLine(_error),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          key: const Key('secret-save'),
          onPressed: _save,
          child: Text(l.save),
        ),
      ],
    );
  }
}

/// Copies the newest backup off the device: "Save as" on Windows (USB stick,
/// another drive), the share sheet on Android (WhatsApp, Files, SD card).
Future<bool> saveBackupCopy(BuildContext context) async {
  final s = context.services;
  final b = s.backups;
  if (b == null) return false;
  var list = await b.list();
  if (list.isEmpty) {
    final st = await b.create();
    if (!st.ok) return false;
    list = await b.list();
  }
  final file = list.first.file;
  final name = p.basename(file.path);
  if (Platform.isAndroid || Platform.isIOS) {
    final r = await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)]),
    );
    if (r.status != ShareResultStatus.success) return false;
  } else {
    final loc = await getSaveLocation(suggestedName: name);
    if (loc == null) return false;
    await file.copy(loc.path);
  }
  await s.settings.write(
    backupExportedKey,
    DateTime.now().toUtc().toIso8601String(),
  );
  return true;
}

/// Whether to remind the owner to copy a backup off the device: backups
/// exist, and none has left the device for a week.
Future<bool> backupReminderDue(
  Future<String?> Function(String) read,
  DateTime now,
  bool hasBackups,
) async {
  if (!hasBackups) return false;
  final last = DateTime.tryParse(await read(backupExportedKey) ?? '');
  return last == null || now.difference(last) > const Duration(days: 7);
}
