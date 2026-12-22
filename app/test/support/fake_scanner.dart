import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pharmacy_manager/ui/scan/code_scanner.dart';

/// A camera that "reads" [next] at once; null is going back without a code.
class FakeScanner implements CodeScanner {
  String? next;
  final targets = <ScanTarget>[];

  @override
  bool get available => true;

  @override
  Future<String?> scan(BuildContext context, ScanTarget target) async {
    targets.add(target);
    return next;
  }
}

/// Replaces the camera until the end of the test.
FakeScanner useFakeScanner() {
  final before = codeScanner;
  addTearDown(() => codeScanner = before);
  final fake = FakeScanner();
  codeScanner = fake;
  return fake;
}
