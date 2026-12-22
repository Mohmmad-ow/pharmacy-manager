import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../common/common.dart';

/// What the camera is looking for.
enum ScanTarget {
  /// The barcode or 2D code on a medicine pack.
  pack({
    BarcodeFormat.ean13,
    BarcodeFormat.ean8,
    BarcodeFormat.upcA,
    BarcodeFormat.code128,
    BarcodeFormat.dataMatrix,
    BarcodeFormat.qrCode,
  }),

  /// The activation code sent as a QR image.
  activation({BarcodeFormat.qrCode});

  const ScanTarget(this.formats);

  final Set<BarcodeFormat> formats;
}

/// Reads one code with the device's camera (F03).
abstract interface class CodeScanner {
  /// Whether this device offers camera scanning. Windows PCs use a USB or
  /// Bluetooth scanner, which types into the same fields.
  bool get available;

  /// The scanned code, or null when the user goes back without one.
  Future<String?> scan(BuildContext context, ScanTarget target);
}

/// The scanner in use; tests replace it.
CodeScanner codeScanner = const CameraCodeScanner();

class CameraCodeScanner implements CodeScanner {
  const CameraCodeScanner();

  @override
  bool get available => Platform.isAndroid;

  @override
  Future<String?> scan(BuildContext context, ScanTarget target) =>
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<String>(
          fullscreenDialog: true,
          builder: (_) => ScanPage(target),
        ),
      );
}

/// The code as a USB scanner would type it.
///
/// Taken from the bytes, not from [Barcode.text]: for GS1 codes the text is
/// the human-readable form with brackets, which cannot be told apart from a
/// bracket inside a batch number. The bytes keep the real group separator.
String codeOf(Barcode b) => utf8.decode(b.bytes, allowMalformed: true).trim();

/// A button that scans a code with the camera. Shows nothing on devices
/// without camera scanning.
class ScanButton extends StatelessWidget {
  const ScanButton({
    super.key,
    required this.onCode,
    this.target = ScanTarget.pack,
  });

  final ValueChanged<String> onCode;
  final ScanTarget target;

  /// The button for a text field's end, or null where it would be empty.
  static Widget? suffix({
    Key? key,
    required ValueChanged<String> onCode,
    ScanTarget target = ScanTarget.pack,
  }) => codeScanner.available
      ? ScanButton(key: key, onCode: onCode, target: target)
      : null;

  @override
  Widget build(BuildContext context) => codeScanner.available
      ? IconButton(
          tooltip: context.l10n.scanWithCamera,
          icon: const Icon(Icons.photo_camera_outlined),
          onPressed: () async {
            // Otherwise the keyboard comes back over the result.
            FocusManager.instance.primaryFocus?.unfocus();
            final code = await codeScanner.scan(context, target);
            if (code != null && code.isNotEmpty && context.mounted) {
              onCode(code);
            }
          },
        )
      : const SizedBox.shrink();
}

/// Full-screen camera that closes with the first code it reads.
class ScanPage extends StatefulWidget {
  const ScanPage(this.target, {super.key});

  final ScanTarget target;

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  late final _camera = ScannerController(
    formats: widget.target.formats,
    detection: DetectionMode.once,
    scanWindow: widget.target == ScanTarget.pack
        ? const ScanWindow.centered(width: 0.85, aspectRatio: 1.5)
        : const ScanWindow.centered(width: 0.8),
  );
  bool _done = false;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _found(BarcodeCapture capture) {
    if (_done || !mounted) return;
    final code = codeOf(capture.barcode);
    if (code.isEmpty) return;
    _done = true;
    HapticFeedback.mediumImpact();
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(l.scanWithCamera),
        actions: [
          ValueListenableBuilder(
            valueListenable: _camera,
            builder: (_, state, _) => state.torch == TorchState.unavailable
                ? const SizedBox.shrink()
                : IconButton(
                    key: const Key('scan-torch'),
                    tooltip: l.scanLight,
                    isSelected: state.torch == TorchState.on,
                    icon: const Icon(Icons.flashlight_off_outlined),
                    selectedIcon: const Icon(Icons.flashlight_on),
                    onPressed: _camera.toggleTorch,
                  ),
          ),
        ],
      ),
      body: BarcodeScanner(
        controller: _camera,
        onDetect: _found,
        placeholderBuilder: (_) =>
            const Center(child: CircularProgressIndicator()),
        errorBuilder: (_, e) => ScanProblem(e, onRetry: _camera.start),
        overlayBuilder: (_, layout) => _Frame(
          layout.scanWindow,
          widget.target == ScanTarget.pack ? l.scanAimPack : l.scanAimQr,
        ),
      ),
    );
  }
}

/// The frame to hold the code in, with a hint under it.
class _Frame extends StatelessWidget {
  const _Frame(this.window, this.hint);

  final Rect window;
  final String hint;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      children: [
        Positioned.fromRect(
          rect: window,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 3),
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          top: window.bottom + 16,
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Text(
                  hint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Why the camera cannot be used, and what to do about it.
class ScanProblem extends StatelessWidget {
  const ScanProblem(this.error, {super.key, required this.onRetry});

  final ScannerException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              size: 48,
              color: Colors.white,
            ),
            const SizedBox(height: 16),
            Text(
              switch (error) {
                CameraPermissionException() => l.cameraDenied,
                CameraInUseException() => l.cameraInUse,
                CameraNotFoundException() ||
                CameraUnsupportedException() => l.cameraMissing,
                CameraFailureException() => l.cameraFailed,
              },
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('scan-retry'),
              onPressed: onRetry,
              child: Text(l.scanRetry),
            ),
          ],
        ),
      ),
    );
  }
}
