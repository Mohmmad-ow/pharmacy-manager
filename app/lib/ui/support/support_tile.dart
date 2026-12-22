import 'package:material_ui/material_ui.dart';

import '../../data/support/support_report.dart';
import '../common/common.dart';
import '../common/save_file.dart';
import '../services_scope.dart';

/// Settings row: shows the support file, then saves or shares it (F20).
class SupportTile extends StatelessWidget {
  const SupportTile({super.key});

  Future<void> _open(BuildContext context) async {
    final l = context.l10n;
    final s = context.services;
    final text = await supportReport(s, log: s.log);
    if (!context.mounted) return;
    final send = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.supportFile),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.supportFileHint),
                const SizedBox(height: 12),
                SelectableText(
                  text,
                  key: const Key('support-text'),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel)),
          FilledButton(
            key: const Key('support-save'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.save),
          ),
        ],
      ),
    );
    if (send != true) return;
    final ok = await saveTextFile('pharmacy-manager-support.txt', text);
    if (ok && context.mounted) context.toast(l.saved);
  }

  @override
  Widget build(BuildContext context) => ListTile(
    key: const Key('support-file'),
    leading: const Icon(Icons.support_agent),
    title: Text(context.l10n.supportFile),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => _open(context),
  );
}
