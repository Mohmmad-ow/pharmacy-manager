import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:material_ui/material_ui.dart';

import '../services_scope.dart';
import 'common.dart';

/// Longest side of a stored logo. Receipts are at most 576 dots wide and the
/// logo takes part of that, so more would only make backups bigger.
const logoMaxSide = 384;

/// Shrinks a picture to at most [logoMaxSide] and encodes it as PNG.
/// Throws when [bytes] is not a picture.
Future<Uint8List> normalizeLogo(Uint8List bytes) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (w, h) {
      final scale = min(1, logoMaxSide / max(w, h));
      return ui.TargetImageSize(
        width: max(1, (w * scale).round()),
        height: max(1, (h * scale).round()),
      );
    },
  );
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}

/// Shows the logo with buttons to choose or remove it.
class LogoField extends StatelessWidget {
  const LogoField({super.key, required this.logo, required this.onChanged});

  final Uint8List? logo;
  final ValueChanged<Uint8List?> onChanged;

  Future<void> _pick(BuildContext context) async {
    final l = context.l10n;
    final x = await openFile(
      acceptedTypeGroups: [
        XTypeGroup(
          label: l.logo,
          extensions: const ['png', 'jpg', 'jpeg', 'webp'],
          mimeTypes: const ['image/png', 'image/jpeg', 'image/webp'],
        ),
      ],
    );
    if (x == null) return;
    try {
      onChanged(await normalizeLogo(await x.readAsBytes()));
    } on Object {
      if (context.mounted) context.toast(l.logoUnreadable);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (logo != null)
          Container(
            key: const Key('logo-preview'),
            color: Colors.white,
            padding: const EdgeInsets.all(4),
            child: Image.memory(logo!, width: 64, height: 64),
          ),
        OutlinedButton.icon(
          key: const Key('logo-pick'),
          onPressed: () => _pick(context),
          icon: const Icon(Icons.image_outlined),
          label: Text(l.chooseLogo),
        ),
        if (logo != null)
          TextButton(
            key: const Key('logo-remove'),
            onPressed: () => onChanged(null),
            child: Text(l.removeLogo),
          ),
      ],
    );
  }
}

/// Settings card: the name and logo printed on receipts.
class PharmacyCard extends StatefulWidget {
  const PharmacyCard({super.key});
  @override
  State<PharmacyCard> createState() => _PharmacyCardState();
}

class _PharmacyCardState extends State<PharmacyCard> {
  final _name = TextEditingController();
  Uint8List? _logo;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    _load();
  }

  Future<void> _load() async {
    final s = context.services;
    final name = await s.pharmacyName();
    final logo = await s.pharmacyLogo();
    if (!mounted) return;
    setState(() {
      _name.text = name ?? '';
      _logo = logo;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = context.l10n;
    final s = context.services;
    if (_name.text.trim().isEmpty) {
      context.toast(l.pharmacyNameRequired);
      return;
    }
    await s.settings.write('pharmacy_name', _name.text.trim());
    await s.savePharmacyLogo(_logo);
    if (mounted) context.toast(l.saved);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: const Key('pharmacy-name'),
              controller: _name,
              decoration: InputDecoration(labelText: l.pharmacyName),
            ),
            const SizedBox(height: 12),
            LogoField(logo: _logo, onChanged: (v) => setState(() => _logo = v)),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('pharmacy-save'),
              onPressed: _save,
              child: Text(l.save),
            ),
          ],
        ),
      ),
    );
  }
}
