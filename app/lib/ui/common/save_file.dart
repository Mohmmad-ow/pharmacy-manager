import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a text file to the user: "Save as" on Windows, the share sheet on
/// Android. Returns false when they cancelled.
Future<bool> saveTextFile(
  String name,
  String text, {
  String mimeType = 'text/plain',
}) async {
  if (Platform.isAndroid || Platform.isIOS) {
    final f = File(p.join((await getTemporaryDirectory()).path, name));
    await f.writeAsString(text, flush: true);
    final r = await SharePlus.instance.share(
      ShareParams(files: [XFile(f.path, mimeType: mimeType)]),
    );
    return r.status == ShareResultStatus.success;
  }
  final loc = await getSaveLocation(suggestedName: name);
  if (loc == null) return false;
  await File(loc.path).writeAsString(text, flush: true);
  return true;
}
