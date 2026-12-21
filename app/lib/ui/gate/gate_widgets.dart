import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../common/common.dart';
import '../theme/app_theme.dart';

/// The owner PIN that opens the data: 6 to 8 digits (D21).
bool validOwnerPin(String pin) => RegExp(r'^\d{6,8}$').hasMatch(pin);

/// A backup password: at least 8 characters.
bool validBackupPassword(String pw) => pw.trim().length >= 8;

/// A centred card used by every screen before the app opens.
class GateFrame extends StatelessWidget {
  const GateFrame({
    super.key,
    required this.title,
    required this.children,
    this.icon = Icons.local_pharmacy,
    this.actions = const [],
  });

  final String title;
  final IconData icon;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        icon,
                        size: 40,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      ...children,
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          runSpacing: 8,
                          children: actions,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Muted explanatory text.
class Hint extends StatelessWidget {
  const Hint(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(
      text,
      style: TextStyle(color: PmTheme.of(context).tokens.text2),
    ),
  );
}

/// Red error text, or nothing.
class ErrorLine extends StatelessWidget {
  const ErrorLine(this.text, {super.key});
  final String? text;
  @override
  Widget build(BuildContext context) => text == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            text!,
            key: const Key('gate-error'),
            style: TextStyle(color: PmTheme.of(context).tokens.danger),
          ),
        );
}

/// A secret field (PIN or password).
class SecretField extends StatelessWidget {
  const SecretField({
    super.key,
    required this.controller,
    required this.label,
    this.digits = false,
    this.onSubmitted,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String label;
  final bool digits;
  final bool autofocus;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextField(
      controller: controller,
      obscureText: true,
      autofocus: autofocus,
      textDirection: TextDirection.ltr,
      keyboardType: digits ? TextInputType.number : TextInputType.text,
      inputFormatters: digits
          ? [FilteringTextInputFormatter.digitsOnly]
          : const [],
      decoration: InputDecoration(labelText: label),
      onSubmitted: onSubmitted,
    ),
  );
}

/// A long code shown as large monospace text, a QR code and a copy button.
class CodeBlock extends StatelessWidget {
  const CodeBlock({super.key, required this.code, this.qr = true});
  final String code;
  final bool qr;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SelectableText(
          code,
          key: const Key('gate-code'),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 22,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.5,
          ),
        ),
        if (qr) ...[
          const SizedBox(height: 12),
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(8),
            child: QrImageView(data: code, size: 160),
          ),
        ],
        TextButton.icon(
          onPressed: () {
            Clipboard.setData(ClipboardData(text: code));
            context.toast(context.l10n.copied);
          },
          icon: Icon(Icons.copy, color: Theme.of(context).colorScheme.primary),
          label: Text(context.l10n.copy),
        ),
      ],
    );
  }
}
