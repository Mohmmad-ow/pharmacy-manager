import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'library_store.dart';

/// Where the app looks for new libraries. Empty until a host is chosen; set
/// it at build time with --dart-define=LIBRARY_MANIFEST_URL=https://…
const libraryManifestUrl = String.fromEnvironment('LIBRARY_MANIFEST_URL');

/// The manifest: `{"version": "2027-01", "url": "https://…/x.phlib"}`. It is
/// not signed; the library file it points to is.
class LibraryUpdater {
  LibraryUpdater({
    this.manifestUrl = libraryManifestUrl,
    this.timeout = const Duration(seconds: 20),
    this.allowHttp = false,
  });

  final String manifestUrl;
  final Duration timeout;

  /// For tests against a local server.
  final bool allowHttp;

  /// Far more than a library of every medicine on the market needs.
  static const maxBytes = 64 * 1024 * 1024;

  bool get configured => manifestUrl.isNotEmpty;

  /// Downloads the library when the manifest names one newer than
  /// [installedVersion]; null when there is nothing newer.
  Future<Uint8List?> download(String? installedVersion) async {
    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final manifest = Uri.parse(manifestUrl);
      final m = jsonDecode(
        utf8.decode(await _get(client, manifest, 64 * 1024)),
      );
      if (m is! Map || m['version'] is! String || m['url'] is! String) {
        throw const FormatException('bad manifest');
      }
      final version = m['version'] as String;
      if (installedVersion != null &&
          version.compareTo(installedVersion) <= 0) {
        return null;
      }
      return await _get(client, manifest.resolve(m['url'] as String), maxBytes);
    } on Exception catch (e) {
      throw LibraryException(LibraryProblem.offline, e);
    } finally {
      client.close(force: true);
    }
  }

  Future<Uint8List> _get(HttpClient client, Uri url, int limit) async {
    if (url.scheme != 'https' && !allowHttp) {
      throw const FormatException('not an https address');
    }
    final res = await (await client.getUrl(url)).close().timeout(timeout);
    if (res.statusCode != 200) throw HttpException('status ${res.statusCode}');
    final out = BytesBuilder(copy: false);
    await for (final chunk in res.timeout(timeout)) {
      out.add(chunk);
      if (out.length > limit) throw const HttpException('file too large');
    }
    return out.takeBytes();
  }
}
