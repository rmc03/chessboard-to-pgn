// Looks for a newer release on GitHub. It runs only when the user asks for it (Ajustes, "Buscar
// actualizaciones"): the one time the app uses the network, and it sends nothing but the request itself.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const String _repository = 'rmc03/chessboard-to-pgn';

/// Public API of the newest release (no token needed). Drafts and pre-releases are not returned.
final Uri latestReleaseApi = Uri.https(
  'api.github.com',
  '/repos/$_repository/releases/latest',
);

/// A published release of the app.
class Release {
  const Release(this.tag);

  /// Git tag, e.g. `v0.4.0`.
  final String tag;

  /// The version without the leading `v`.
  String get version => tag.startsWith('v') ? tag.substring(1) : tag;

  /// Its download page. Built here from the tag, so nothing else in the answer decides what gets opened.
  Uri get page => Uri.https('github.com', '/$_repository/releases/tag/$tag');
}

/// Asks for the newest release. Throws when it cannot be known (no network, GitHub refused, odd answer).
typedef FetchReleaseFn = Future<Release> Function();

Future<Release> fetchLatestRelease({
  Uri? url,
  Duration timeout = const Duration(seconds: 10),
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  Future<Release> ask() async {
    final request = await client.getUrl(url ?? latestReleaseApi);
    request.headers
      ..set(HttpHeaders.userAgentHeader, 'chess-to-pgn')
      ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json');
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}');
    }
    return parseRelease(await response.transform(utf8.decoder).join());
  }

  try {
    return await ask().timeout(timeout);
  } finally {
    client.close(force: true);
  }
}

/// Reads the answer of [latestReleaseApi].
Release parseRelease(String body) {
  if (jsonDecode(body) case {'tag_name': final String tag}
      when _numbers(tag) != null) {
    return Release(tag);
  }
  throw const FormatException('Not a release');
}

/// Whether version [latest] comes after [current]. Both are dotted numbers, with or without a leading `v`; a
/// build suffix (`+5`) is ignored, and anything unreadable is never "newer".
bool isNewerVersion(String latest, String current) {
  final a = _numbers(latest);
  final b = _numbers(current);
  if (a == null || b == null) return false;
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : 0;
    final y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

List<int>? _numbers(String version) {
  final match = RegExp(r'^v?(\d+(?:\.\d+)*)(?:\+\d+)?$').firstMatch(version);
  return match?.group(1)!.split('.').map(int.parse).toList();
}
