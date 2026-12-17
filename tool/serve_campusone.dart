import 'dart:io';

import 'package:campusone_simple/campus_workspace/server.dart';

Future<void> main() async {
  final environment = Platform.environment;
  final directory = Directory(
    environment['CAMPUSONE_WEB_DIRECTORY'] ?? 'build/web',
  );
  if (!File('${directory.path}/index.html').existsSync()) {
    stderr.writeln(
      'Build the Flutter web app before starting the CampusOne server.',
    );
    exitCode = 1;
    return;
  }

  final port = int.parse(environment['PORT'] ?? '3000');
  final publicOrigin = environment['CAMPUSONE_PUBLIC_ORIGIN'];
  final bind = InternetAddress(environment['CAMPUSONE_BIND'] ?? '127.0.0.1');
  if (!bind.isLoopback && publicOrigin == null) {
    stderr.writeln('Set CAMPUSONE_PUBLIC_ORIGIN when binding beyond loopback.');
    exitCode = 1;
    return;
  }
  final api = CampusApiProxy(
    Uri.parse(environment['CAMPUSONE_API_URL'] ?? CampusApiProxy.defaultApi),
    publicOrigin: publicOrigin,
  );
  final server = await HttpServer.bind(bind, port);
  stdout.writeln('CampusOne is listening on port $port.');
  await for (final request in server) {
    _serve(directory, api, request);
  }
}

Future<void> _serve(
  Directory directory,
  CampusApiProxy api,
  HttpRequest request,
) async {
  if (request.uri.path.startsWith('/api/v1/')) {
    await api.handle(request);
    return;
  }
  final response = request.response;
  if (request.method != 'GET' && request.method != 'HEAD') {
    response.statusCode = HttpStatus.methodNotAllowed;
    await response.close();
    return;
  }
  final parts = request.uri.pathSegments.where((part) => part.isNotEmpty);
  if (parts.any(
    (part) => part.startsWith('.') || part.contains('/') || part.contains('\\'),
  )) {
    response.statusCode = HttpStatus.notFound;
    await response.close();
    return;
  }
  final path = '${directory.path}/${parts.join('/')}';
  var file = File(path);
  if (await Directory(path).exists()) file = File('$path/index.html');
  if (!await file.exists()) {
    response.statusCode = HttpStatus.notFound;
    await response.close();
    return;
  }
  response.headers.set(
    HttpHeaders.contentTypeHeader,
    (campusContentType(file.path) ?? ContentType.binary).toString(),
  );
  response.contentLength = await file.length();
  if (request.method == 'GET') await response.addStream(file.openRead());
  await response.close();
}
