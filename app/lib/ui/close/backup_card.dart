import 'package:material_ui/material_ui.dart';

import '../../data/backup/backup_service.dart';
import '../common/common.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';
import '../gate/security_card.dart' show saveBackupCopy;
import 'close_screen.dart' show clockTime;

/// Settings card: the latest backup on this device and "Back up now" (F16).
/// Copying off the device and restoring come with issue #28.
class BackupCard extends StatefulWidget {
  const BackupCard({super.key});

  @override
  State<BackupCard> createState() => _BackupCardState();
}

class _BackupCardState extends State<BackupCard> {
  Future<List<BackupInfo>>? _list;
  bool _busy = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _list ??= context.services.backups?.list();
  }

  Future<void> _backUpNow() async {
    final b = context.services.backups;
    if (b == null) return;
    final l = context.l10n;
    setState(() => _busy = true);
    final st = await b.create();
    if (!mounted) return;
    context.toast(st.ok ? l.backupSaved : l.backupFailed);
    setState(() {
      _busy = false;
      _list = b.list();
    });
  }

  Future<void> _saveCopy() async {
    final l = context.l10n;
    setState(() => _busy = true);
    final ok = await saveBackupCopy(context);
    if (!mounted) return;
    if (ok) context.toast(l.backupCopySaved);
    setState(() {
      _busy = false;
      _list = context.services.backups?.list();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = PmTheme.of(context).tokens;
    final b = context.services.backups;
    if (b == null) return const SizedBox.shrink();
    return Card(
      child: FutureBuilder<List<BackupInfo>>(
        future: _list,
        builder: (context, snap) {
          final latest = (snap.data ?? const []).firstOrNull;
          final when = latest == null
              ? null
              : '${context.fmt.date(latest.header.createdAt)} '
                    '${clockTime(context, latest.header.createdAt)}';
          return ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: Text(l.backupTitle),
            subtitle: Text(
              key: const Key('backup-last'),
              when == null
                  ? l.backupNone
                  : '${l.backupLast(when)}\n${l.backupKept(context.fmt.digits('${b.keep}'))}',
              style: TextStyle(color: t.text2),
            ),
            isThreeLine: when != null,
            trailing: Wrap(
              spacing: 8,
              children: [
                OutlinedButton(
                  key: const Key('backup-now'),
                  onPressed: _busy ? null : _backUpNow,
                  child: Text(l.backupNow),
                ),
                FilledButton.tonal(
                  key: const Key('backup-save-copy'),
                  onPressed: _busy ? null : _saveCopy,
                  child: Text(l.saveBackupCopy),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
