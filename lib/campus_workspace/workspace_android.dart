import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import 'server.dart';

const _host = '127.0.0.1';
const _port = 17896;
const _origin = 'http://$_host:$_port';
const _assets = 'assets/campus/';
Future<HttpServer>? _server;

Future<HttpServer> _startServer() async {
  final api = CampusApiProxy(
    Uri.parse(
      const String.fromEnvironment(
        'CAMPUSONE_API_URL',
        defaultValue: CampusApiProxy.defaultApi,
      ),
    ),
    publicOrigin: _origin,
  );
  try {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
    server.listen((request) => _serve(api, request));
    return server;
  } catch (_) {
    api.close();
    _server = null;
    rethrow;
  }
}

Future<void> _serve(CampusApiProxy api, HttpRequest request) async {
  if (request.headers.value(HttpHeaders.hostHeader) != '$_host:$_port') {
    request.response.statusCode = HttpStatus.forbidden;
    await request.response.close();
    return;
  }
  if (request.uri.path.startsWith('/api/v1/')) {
    await api.handle(request);
    return;
  }
  final response = request.response;
  final files = request.uri.pathSegments;
  if (request.method != 'GET' ||
      files.isEmpty ||
      files.any(
        (part) =>
            part.isEmpty ||
            part.startsWith('.') ||
            part.contains('/') ||
            part.contains('\\'),
      )) {
    response.statusCode = HttpStatus.notFound;
    await response.close();
    return;
  }
  final name = files.join('/');
  try {
    final bytes = await rootBundle.load('$_assets$name');
    response.headers.contentType =
        campusContentType(name) ?? ContentType.binary;
    response.add(
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
  } on FlutterError {
    response.statusCode = HttpStatus.notFound;
  }
  await response.close();
}

class CampusWorkspace extends StatefulWidget {
  const CampusWorkspace({super.key, required this.path});

  final String path;

  @override
  State<CampusWorkspace> createState() => _CampusWorkspaceState();
}

class _CampusWorkspaceState extends State<CampusWorkspace> {
  late final WebViewController _controller;
  bool _ready = false;
  bool _failed = false;
  bool _channelsReady = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController();
    _load();
  }

  Future<List<String>> _selectFiles(FileSelectorParams params) async {
    final accepted = params.acceptTypes
        .where((type) => type.contains('/'))
        .toList();
    final filters = accepted.isEmpty
        ? const <XTypeGroup>[]
        : [XTypeGroup(label: 'Documents', mimeTypes: accepted)];
    final files = params.mode == FileSelectorMode.openMultiple
        ? await openFiles(acceptedTypeGroups: filters)
        : [await openFile(acceptedTypeGroups: filters)];
    return files.whereType<XFile>().map((file) {
      if (file.path.startsWith('content://')) return file.path;
      return Uri.file(file.path).toString();
    }).toList();
  }

  Future<void> _openPdf(JavaScriptMessage message) async {
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      final uri = Uri.parse(data['url'] as String);
      const storageOrigin = String.fromEnvironment('CAMPUSONE_STORAGE_ORIGIN');
      final isCampusStorage =
          uri.host.endsWith('.r2.cloudflarestorage.com') ||
          uri.host.endsWith('.r2.dev') ||
          (storageOrigin.isNotEmpty && uri.origin == storageOrigin);
      if (!mounted ||
          uri.scheme != 'https' ||
          uri.userInfo.isNotEmpty ||
          !isCampusStorage) {
        throw const FormatException('Invalid CampusOne file link.');
      }
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(data['name'] as String)),
            body: PdfViewer.uri(uri),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this study file.')),
        );
      }
    }
  }

  Future<void> _saveFile(JavaScriptMessage message) async {
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      final encoded = data['content'] as String;
      if (encoded.length > 32 * 1024 * 1024) {
        throw const FormatException('Export is too large.');
      }
      final saved = await const MethodChannel('campusone/export')
          .invokeMethod<bool>('save', {
            'bytes': base64Decode(encoded),
            'name': (data['name'] as String).replaceAll(RegExp(r'[/\\]'), '_'),
            'type': data['type'] as String,
          });
      if (saved == true && mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('File saved.')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save this file.')),
        );
      }
    }
  }

  Future<void> _load() async {
    setState(() {
      _ready = false;
      _failed = false;
    });
    try {
      await (_server ??= _startServer());
      await _controller.setJavaScriptMode(JavaScriptMode.unrestricted);
      if (!_channelsReady) {
        await _controller.addJavaScriptChannel(
          'CampusOnePdf',
          onMessageReceived: _openPdf,
        );
        await _controller.addJavaScriptChannel(
          'CampusOneExport',
          onMessageReceived: _saveFile,
        );
        _channelsReady = true;
      }

      await _controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            final uri = Uri.tryParse(request.url);
            if (!request.isMainFrame ||
                (uri?.scheme == 'http' &&
                    uri?.host == _host &&
                    uri?.port == _port)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageFinished: (_) => _controller.runJavaScript(r'''
          if (!window.campusOneDownloadsInstalled) {
            window.campusOneDownloadsInstalled = true;
            document.addEventListener('click', async (event) => {
              const link = event.target?.closest?.('a[download]');
              if (!link || !link.href.startsWith('blob:')) return;
              event.preventDefault();
              try {
                const blob = await (await fetch(link.href)).blob();
                const reader = new FileReader();
                reader.onload = () => CampusOneExport.postMessage(JSON.stringify({
                  name: link.download, type: blob.type.split(';')[0],
                  content: String(reader.result).split(',')[1]
                }));
                reader.readAsDataURL(blob);
              } catch (_) {
                CampusOneExport.postMessage('{}');
              }
            }, true);
          }
        '''),
          onWebResourceError: (error) {
            if (mounted && error.isForMainFrame == true) {
              setState(() => _failed = true);
            }
          },
        ),
      );
      final platform = _controller.platform;
      if (platform is AndroidWebViewController) {
        await platform.setOnShowFileSelector(_selectFiles);
      }
      await _controller.loadRequest(
        Uri.parse('$_origin/index.html').replace(fragment: widget.path),
      );
      if (mounted) setState(() => _ready = true);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return Center(
        child: TextButton(
          onPressed: _load,
          child: const Text('Could not open this feature. Retry'),
        ),
      );
    }
    if (!_ready) return const Center(child: CircularProgressIndicator());
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        } else if (context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: WebViewWidget(controller: _controller),
    );
  }
}
