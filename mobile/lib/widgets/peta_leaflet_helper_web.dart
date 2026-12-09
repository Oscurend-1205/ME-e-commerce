import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

typedef LeafletPinCallback = void Function(double lat, double lng);
typedef LeafletControllerSetter = void Function(
  void Function(double lat, double lng) flyToFn,
);

final Set<String> _registeredViews = <String>{};
final Map<String, LeafletPinCallback> _pinCallbacks = <String, LeafletPinCallback>{};
bool _messageListenerInstalled = false;

Widget buildLeafletWebView({
  required String htmlContent,
  required String viewKey,
  required LeafletPinCallback onPinMoved,
  required LeafletControllerSetter onControllerReady,
}) {
  final viewType = 'leaflet-map-$viewKey';
  _pinCallbacks[viewKey] = onPinMoved;
  web.HTMLIFrameElement? activeIframe;

  if (!_registeredViews.contains(viewType)) {
    _registeredViews.add(viewType);
    ui_web.platformViewRegistry.registerViewFactory(viewType, (int viewId) {
      final iframe =
          web.document.createElement('iframe') as web.HTMLIFrameElement;
      iframe.srcdoc = htmlContent.toJS;
      iframe.style.border = 'none';
      iframe.style.width = '100%';
      iframe.style.height = '100%';
      iframe.allow = 'geolocation *';
      activeIframe = iframe;

      onControllerReady((double lat, double lng) {
        final msg = jsonEncode({
          'type': 'fly_to',
          'lat': lat,
          'lng': lng,
        });
        activeIframe?.contentWindow?.postMessage(msg.toJS, '*'.toJS);
      });

      return iframe;
    });
  }

  if (!_messageListenerInstalled) {
    _messageListenerInstalled = true;
    web.window.addEventListener(
      'message',
      (web.Event event) {
        final msgEvent = event as web.MessageEvent;
        final raw = msgEvent.data;
        if (raw == null) return;
        try {
          final decoded = jsonDecode(raw.dartify().toString());
          if (decoded is Map && decoded['type'] == 'leaflet_pin_moved') {
            final lat = (decoded['lat'] as num).toDouble();
            final lng = (decoded['lng'] as num).toDouble();
            for (final cb in _pinCallbacks.values) {
              cb(lat, lng);
            }
          }
        } catch (_) {}
      }.toJS,
    );
  }

  return HtmlElementView(viewType: viewType);
}
