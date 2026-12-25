import 'dart:io';

import 'package:chessboard_pgn/src/update.dart';
import 'package:flutter_test/flutter_test.dart';

/// A local stand-in for GitHub that answers one request.
Future<(Uri, List<HttpHeaders>)> _server(int status, String body) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  addTearDown(() => server.close(force: true));
  final seen = <HttpHeaders>[];
  server.listen((request) {
    seen.add(request.headers);
    request.response
      ..statusCode = status
      ..write(body);
    request.response.close();
  });
  return (Uri.parse('http://127.0.0.1:${server.port}/latest'), seen);
}

void main() {
  test('compares versions by number, not by text', () {
    expect(isNewerVersion('0.10.0', '0.9.0'), isTrue);
    expect(isNewerVersion('v1.0', '0.4.0'), isTrue);
    expect(isNewerVersion('0.4.1', '0.4.0'), isTrue);
    expect(isNewerVersion('0.4.0', '0.4.0+5'), isFalse);
    expect(isNewerVersion('0.4', '0.4.0'), isFalse);
    expect(isNewerVersion('0.3.0', '0.4.0'), isFalse);
    expect(isNewerVersion('nightly', '0.4.0'), isFalse);
  });

  test('the download page is built from the tag alone', () {
    final release = parseRelease(
      '{"tag_name": "v0.5.0", "html_url": "https://example.com/other"}',
    );
    expect(release.version, '0.5.0');
    expect(
      release.page.toString(),
      'https://github.com/rmc03/chessboard-to-pgn/releases/tag/v0.5.0',
    );
  });

  test('an answer that is not a release is an error', () {
    for (final body in ['{}', '[]', '{"tag_name": "../x"}', 'nope']) {
      expect(() => parseRelease(body), throwsFormatException, reason: body);
    }
  });

  test('asks for the latest release with a generic client name', () async {
    final (url, seen) = await _server(200, '{"tag_name": "v0.5.0"}');
    expect((await fetchLatestRelease(url: url)).version, '0.5.0');
    expect(seen.single.value(HttpHeaders.userAgentHeader), 'chess-to-pgn');
  });

  test('a refusal from the server is an error', () async {
    final (url, _) = await _server(403, '{"message": "rate limit"}');
    await expectLater(
      fetchLatestRelease(url: url),
      throwsA(isA<HttpException>()),
    );
  });
}
