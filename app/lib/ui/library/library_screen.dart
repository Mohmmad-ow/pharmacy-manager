import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/library/library_store.dart';
import '../../data/library/library_updater.dart';
import '../../domain/catalogue/catalogue.dart' show isoDate;
import '../../domain/library/library.dart';
import '../../domain/money/money.dart';
import '../common/common.dart';
import '../l10n/app_localizations.dart';
import '../services_scope.dart';
import '../theme/app_theme.dart';

/// Settings → Medicine library (F13): what is installed, loading a new one,
/// and the values that wait for a decision.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key, this.updater});

  /// For tests; the app uses the address it was built with.
  final LibraryUpdater? updater;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  late final _updater = widget.updater ?? LibraryUpdater();
  MedicineLibrary? _lib;
  List<LibraryDifference> _diffs = const [];
  List<({String id, String nameAr, String nameEn})> _removed = const [];
  bool _supported = false;
  bool _busy = true;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _refresh();
  }

  Future<void> _refresh() async {
    final s = context.services;
    final lib = await s.library?.installed();
    final diffs = lib == null
        ? const <LibraryDifference>[]
        : await s.libraryLinks.differences(lib.items);
    final removed = await s.libraryLinks.removed();
    final licence = await s.vault?.licence();
    if (!mounted) return;
    setState(() {
      _lib = lib;
      _diffs = diffs;
      _removed = removed;
      // Only updates over the internet end with support (D12); a library
      // from a file always loads.
      _supported =
          licence != null &&
          isoDate(s.today).compareTo(licence.supportUntil) <= 0;
      _busy = false;
    });
  }

  Future<void> _install(Future<Uint8List?> Function() get) async {
    final l = context.l10n;
    final s = context.services;
    setState(() => _busy = true);
    try {
      final bytes = await get();
      if (bytes != null) {
        final r = await s.installLibrary(bytes);
        if (mounted) {
          context.toast(
            l.libraryLoaded(
              context.fmt.number(r.updated + r.linked),
              context.fmt.number(r.differences),
            ),
          );
        }
      }
    } on LibraryException catch (e) {
      if (mounted) context.toast(libraryProblemText(l, e.problem));
    }
    if (mounted) await _refresh();
  }

  Future<Uint8List?> _pick() async {
    final x = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: context.l10n.medicineLibrary,
          extensions: const ['phlib'],
          // Android knows no type for our extension.
          mimeTypes: const ['*/*'],
        ),
      ],
    );
    return x?.readAsBytes();
  }

  Future<Uint8List?> _online() async {
    final l = context.l10n;
    final bytes = await _updater.download(_lib?.info.version);
    if (bytes == null && mounted) context.toast(l.libraryUpToDate);
    return bytes;
  }

  Future<void> _resolve(List<LibraryDifference> d, {required bool take}) async {
    final s = context.services;
    await s.libraryLinks.resolve(d, takeLibrary: take, userId: s.userId);
    if (mounted) await _refresh();
  }

  Future<void> _resolveAll({required bool take}) async {
    final l = context.l10n;
    final ok = await confirm(
      context,
      message: l.resolveAllConfirm(context.fmt.number(_diffs.length)),
      confirmLabel: take ? l.takeAllLibrary : l.keepAllMine,
    );
    if (ok && mounted) await _resolve(_diffs, take: take);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final f = context.fmt;
    final t = PmTheme.of(context).tokens;
    final lib = _lib;
    return Scaffold(
      appBar: AppBar(title: Text(l.medicineLibrary)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          ReadableWidth(
            maxWidth: 720,
            child: Card(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lib == null
                          ? l.noLibrary
                          : l.libraryVersion(
                              // Keeps 2027-01 in order in Arabic text.
                              '\u2066${lib.info.version}\u2069',
                              f.number(lib.info.items),
                            ),
                      key: const Key('library-version'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lib == null ? l.noLibraryHint : lib.info.source,
                      style: TextStyle(color: t.text2),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const Key('library-load'),
                          onPressed: _busy ? null : () => _install(_pick),
                          icon: const Icon(Icons.folder_open),
                          label: Text(l.libraryLoadFile),
                        ),
                        if (_updater.configured)
                          OutlinedButton.icon(
                            key: const Key('library-online'),
                            onPressed: _busy || !_supported
                                ? null
                                : () => _install(_online),
                            icon: const Icon(Icons.cloud_download_outlined),
                            label: Text(l.libraryCheckOnline),
                          ),
                      ],
                    ),
                    if (_updater.configured && !_supported && !_busy) ...[
                      const SizedBox(height: 8),
                      Text(
                        l.librarySupportEnded,
                        style: TextStyle(color: t.text2),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (_diffs.isNotEmpty) ...[
            const SizedBox(height: 16),
            ReadableWidth(
              maxWidth: 720,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.differencesTitle(f.number(_diffs.length)),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(l.differencesHint, style: TextStyle(color: t.text2)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton(
                        key: const Key('keep-all'),
                        onPressed: _busy
                            ? null
                            : () => _resolveAll(take: false),
                        child: Text(l.keepAllMine),
                      ),
                      TextButton(
                        key: const Key('take-all'),
                        onPressed: _busy ? null : () => _resolveAll(take: true),
                        child: Text(l.takeAllLibrary),
                      ),
                    ],
                  ),
                  for (final d in _diffs)
                    _DifferenceCard(
                      key: ValueKey('${d.medicineId}-${d.field.code}'),
                      d,
                      onKeep: _busy ? null : () => _resolve([d], take: false),
                      onTake: _busy ? null : () => _resolve([d], take: true),
                    ),
                ],
              ),
            ),
          ],
          if (_removed.isNotEmpty) ...[
            const SizedBox(height: 16),
            ReadableWidth(
              maxWidth: 720,
              child: ExpansionTile(
                key: const Key('library-removed'),
                title: Text(l.notInLibraryTitle(f.number(_removed.length))),
                subtitle: Text(l.notInLibraryHint),
                children: [
                  for (final m in _removed)
                    ListTile(
                      title: Text(medicineName(context, m.nameAr, m.nameEn)),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DifferenceCard extends StatelessWidget {
  const _DifferenceCard(this.d, {super.key, this.onKeep, this.onTake});

  final LibraryDifference d;
  final VoidCallback? onKeep;
  final VoidCallback? onTake;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    String show(Object? v) => switch (v) {
      null || '' => '—',
      final bool b => b ? l.yes : l.no,
      final int n => context.fmt.money(Iqd(n)),
      _ => '$v',
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${medicineName(context, d.nameAr, d.nameEn)} · '
              '${libraryFieldText(l, d.field)}',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text('${l.mineValue}: ${show(d.mine)}'),
            Text('${l.libraryValue}: ${show(d.theirs)}'),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                OutlinedButton(onPressed: onKeep, child: Text(l.keepMine)),
                FilledButton.tonal(
                  onPressed: onTake,
                  child: Text(l.takeLibrary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String libraryProblemText(AppLocalizations l, LibraryProblem p) => switch (p) {
  LibraryProblem.unreadable => l.libraryUnreadable,
  LibraryProblem.badSignature => l.libraryBadSignature,
  LibraryProblem.newerFormat => l.libraryNewerFormat,
  LibraryProblem.older => l.libraryOlder,
  LibraryProblem.offline => l.libraryOffline,
};

String libraryFieldText(AppLocalizations l, LibraryField f) => switch (f) {
  LibraryField.nameAr => l.tradeNameAr,
  LibraryField.nameEn => l.tradeNameEn,
  LibraryField.scientificName => l.scientificName,
  LibraryField.strength => l.strength,
  LibraryField.form => l.dosageForm,
  LibraryField.category => l.category,
  LibraryField.price => l.packPrice,
  LibraryField.officialPrice => l.officialPriceUnit,
  LibraryField.prescriptionOnly => l.prescriptionOnly,
  LibraryField.chronic => l.chronic,
  LibraryField.keepCold => l.keepCold,
};
