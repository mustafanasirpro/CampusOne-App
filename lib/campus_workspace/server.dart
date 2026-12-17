import 'dart:io';

class CampusApiProxy {
  CampusApiProxy(this.upstream, {this.publicOrigin}) {
    final loopback =
        upstream.host == 'localhost' || upstream.host == '127.0.0.1';
    if (upstream.userInfo.isNotEmpty ||
        upstream.host.isEmpty ||
        !(upstream.scheme == 'https' ||
            (upstream.scheme == 'http' && loopback))) {
      throw ArgumentError('The CampusOne API requires HTTPS.');
    }
  }

  static const defaultApi =
      'https://campusone-backend-otc4.onrender.com/api/v1';

  final Uri upstream;
  final String? publicOrigin;
  final HttpClient _client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 20)
    ..findProxy = HttpClient.findProxyFromEnvironment
    ..autoUncompress = false;

  Future<void> handle(HttpRequest request) async {
    final response = request.response;
    response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
    final expectedOrigin =
        publicOrigin ??
        'http://${request.headers.value(HttpHeaders.hostHeader)}';
    final origin = request.headers.value('origin');
    final site = request.headers.value('sec-fetch-site');
    final readOnly = request.method == 'GET' || request.method == 'HEAD';
    if (site == 'cross-site' ||
        (origin != null && origin != expectedOrigin) ||
        (!readOnly && origin != expectedOrigin)) {
      response.statusCode = HttpStatus.forbidden;
      await response.close();
      return;
    }

    final segments = request.uri.pathSegments.skip(2);
    if (segments.any(
      (value) =>
          value == '.' ||
          value == '..' ||
          value.contains('/') ||
          value.contains('\\'),
    )) {
      response.statusCode = HttpStatus.badRequest;
      await response.close();
      return;
    }
    final destination = upstream.replace(
      pathSegments: [
        ...upstream.pathSegments.where((s) => s.isNotEmpty),
        ...segments,
      ],
      query: request.uri.hasQuery ? request.uri.query : null,
    );

    try {
      final outbound = await _client.openUrl(request.method, destination);
      outbound.followRedirects = false;
      for (final name in [
        'accept',
        'authorization',
        'content-type',
        'cookie',
        'range',
      ]) {
        final values = request.headers[name];
        if (values != null) outbound.headers.set(name, values);
      }
      outbound.headers.set('accept-encoding', 'identity');
      if (request.contentLength >= 0) {
        outbound.contentLength = request.contentLength;
      }
      await outbound.addStream(request);
      final result = await outbound.close().timeout(
        const Duration(seconds: 50),
      );
      response.statusCode = result.statusCode;
      for (final name in [
        'content-type',
        'content-encoding',
        'content-disposition',
        'content-range',
        'accept-ranges',
      ]) {
        final values = result.headers[name];
        if (values != null) response.headers.set(name, values);
      }
      for (final value
          in result.headers[HttpHeaders.setCookieHeader] ?? const <String>[]) {
        // The browser keeps the existing host-only, HttpOnly refresh cookie
        // on the app origin, where /api/v1/auth is served by this proxy.
        final local =
            expectedOrigin.startsWith('http://127.0.0.1:') ||
            expectedOrigin.startsWith('http://localhost:');
        final cookie = value.replaceAll(
          RegExp(r';\s*SameSite=None', caseSensitive: false),
          '; SameSite=Lax',
        );
        response.headers.add(
          HttpHeaders.setCookieHeader,
          local
              ? cookie.replaceAll(
                  RegExp(r';\s*Secure\b', caseSensitive: false),
                  '',
                )
              : cookie,
        );
      }
      await response.addStream(result);
      await response.close();
    } catch (_) {
      try {
        response.statusCode = HttpStatus.badGateway;
        response.headers.contentType = ContentType.json;
        response.write(
          '{"message":"CampusOne could not reach the campus service. Please try again."}',
        );
      } on StateError {
        // The connection failed after the response had started streaming.
      }
      await response.close();
    }
  }

  void close() => _client.close(force: true);
}

ContentType? campusContentType(String file) {
  final extension = file.split('.').last.toLowerCase();
  return switch (extension) {
    'html' => ContentType.html,
    'js' || 'mjs' => ContentType('application', 'javascript', charset: 'utf-8'),
    'css' => ContentType('text', 'css', charset: 'utf-8'),
    'json' || 'map' => ContentType.json,
    'wasm' => ContentType('application', 'wasm'),
    'png' => ContentType('image', 'png'),
    'jpg' || 'jpeg' => ContentType('image', 'jpeg'),
    'svg' => ContentType('image', 'svg+xml'),
    'woff2' => ContentType('font', 'woff2'),
    'pdf' => ContentType('application', 'pdf'),
    _ => null,
  };
}
