import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

class CampusWorkspace extends StatelessWidget {
  const CampusWorkspace({super.key, required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (element) {
        final frame = element as web.HTMLIFrameElement;
        frame.title = 'CampusOne workspace';
        frame.src = Uri.base
            .resolve('assets/assets/campus/index.html')
            .replace(fragment: path)
            .toString();
        frame.style
          ..width = '100%'
          ..height = '100%'
          ..border = '0';
        frame.setAttribute(
          'sandbox',
          'allow-scripts allow-same-origin allow-forms allow-downloads allow-modals',
        );
        frame.setAttribute('allow', 'clipboard-write; fullscreen');
      },
    );
  }
}
