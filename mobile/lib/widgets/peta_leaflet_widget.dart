import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show Factory, kIsWeb;
import 'package:flutter/gestures.dart'
    show EagerGestureRecognizer, OneSequenceGestureRecognizer;
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_windows/webview_windows.dart' as win_wv;

import '../services/pengendali_tampilan.dart';
import '../theme.dart';
import 'peta_leaflet_helper.dart';

class PengendaliPetaLeaflet {
  void Function(double lat, double lng)? _flyToCallback;

  void pindahkanKe(double lat, double lng) {
    _flyToCallback?.call(lat, lng);
  }

  void _pasang(void Function(double lat, double lng) fn) {
    _flyToCallback = fn;
  }
}

/// Widget peta interaktif berbasis Leaflet.js (OpenStreetMap)
/// Mendukung Android/iOS (webview_flutter), Web (iframe), dan Windows (webview_windows).
class PetaLeafletWidget extends StatefulWidget {
  final double latitudeAwal;
  final double longitudeAwal;
  final double tinggi;
  final PengendaliPetaLeaflet? pengendali;
  final void Function(double lat, double lng) onLokasiDipilih;
  final VoidCallback? onKlikGps;
  final bool sedangMemuatGps;

  const PetaLeafletWidget({
    super.key,
    required this.latitudeAwal,
    required this.longitudeAwal,
    this.tinggi = 230,
    this.pengendali,
    required this.onLokasiDipilih,
    this.onKlikGps,
    this.sedangMemuatGps = false,
  });

  @override
  State<PetaLeafletWidget> createState() => _PetaLeafletWidgetState();
}

class _PetaLeafletWidgetState extends State<PetaLeafletWidget> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  WebViewController? _mobileController;
  win_wv.WebviewController? _windowsController;
  bool _windowsSiap = false;
  bool _petaSiap = false;
  late final String _webViewKey;

  @override
  void initState() {
    super.initState();
    _webViewKey = DateTime.now().microsecondsSinceEpoch.toString();
    _inisialisasiPeta();
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _windowsController?.dispose();
    super.dispose();
  }

  String _buatHtmlLeaflet(double lat, double lng) {
    return '''
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <style>
    html, body, #map {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
      background: #f3f4f6;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    }
    .pin-info {
      position: absolute;
      bottom: 8px;
      left: 8px;
      z-index: 999;
      background: rgba(17, 24, 39, 0.82);
      color: #fff;
      font-size: 11px;
      padding: 4px 8px;
      border-radius: 3px;
      pointer-events: none;
    }
  </style>
</head>
<body>
  <div id="map"></div>
  <div class="pin-info" id="info">Ketuk peta atau geser pin untuk pilih titik</div>
  <script>
    var initLat = $lat;
    var initLng = $lng;
    var map = L.map('map', { zoomControl: true }).setView([initLat, initLng], 16);

    L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19,
      attribution: '&copy; OpenStreetMap'
    }).addTo(map);

    var marker = L.marker([initLat, initLng], { draggable: true }).addTo(map);

    function kirimKoordinat(newLat, newLng) {
      var payload = JSON.stringify({
        type: 'leaflet_pin_moved',
        lat: Number(newLat.toFixed(6)),
        lng: Number(newLng.toFixed(6))
      });
      document.getElementById('info').textContent =
        newLat.toFixed(5) + ', ' + newLng.toFixed(5);

      if (window.LeafletChannel && window.LeafletChannel.postMessage) {
        window.LeafletChannel.postMessage(payload);
      } else if (window.chrome && window.chrome.webview && window.chrome.webview.postMessage) {
        window.chrome.webview.postMessage(payload);
      } else if (window.parent) {
        window.parent.postMessage(payload, '*');
      }
    }

    marker.on('dragend', function(e) {
      var pos = marker.getLatLng();
      map.panTo(pos);
      kirimKoordinat(pos.lat, pos.lng);
    });

    map.on('click', function(e) {
      marker.setLatLng(e.latlng);
      map.panTo(e.latlng);
      kirimKoordinat(e.latlng.lat, e.latlng.lng);
    });

    window.pindahkanMarker = function(newLat, newLng) {
      var pos = L.latLng(newLat, newLng);
      marker.setLatLng(pos);
      map.setView(pos, 17, { animate: true });
      document.getElementById('info').textContent =
        newLat.toFixed(5) + ', ' + newLng.toFixed(5);
    };

    window.addEventListener('message', function(event) {
      try {
        var data = typeof event.data === 'string' ? JSON.parse(event.data) : event.data;
        if (data && data.type === 'fly_to') {
          window.pindahkanMarker(Number(data.lat), Number(data.lng));
        }
      } catch (err) {}
    });
  </script>
</body>
</html>
''';
  }

  Future<void> _inisialisasiPeta() async {
    final html = _buatHtmlLeaflet(widget.latitudeAwal, widget.longitudeAwal);

    if (kIsWeb) {
      _tampilan.perbarui(() => _petaSiap = true);
      return;
    }

    if (Platform.isWindows) {
      try {
        final ctrl = win_wv.WebviewController();
        await ctrl.initialize();
        await ctrl.setBackgroundColor(Colors.white);
        ctrl.webMessage.listen((raw) {
          _tanganiPesanJs(raw.toString());
        });
        await ctrl.loadStringContent(html);
        if (!mounted) return;
        _windowsController = ctrl;
        widget.pengendali?._pasang((lat, lng) {
          ctrl.executeScript('window.pindahkanMarker($lat, $lng);');
        });
        _tampilan.perbarui(() {
          _windowsSiap = true;
          _petaSiap = true;
        });
      } catch (_) {
        if (mounted) _tampilan.perbarui(() => _petaSiap = true);
      }
      return;
    }

    // Android & iOS
    try {
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel(
          'LeafletChannel',
          onMessageReceived: (message) {
            _tanganiPesanJs(message.message);
          },
        )
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (mounted) _tampilan.perbarui(() => _petaSiap = true);
            },
          ),
        )
        ..loadHtmlString(html);

      _mobileController = controller;
      widget.pengendali?._pasang((lat, lng) {
        controller.runJavaScript('window.pindahkanMarker($lat, $lng);');
      });
    } catch (_) {
      if (mounted) _tampilan.perbarui(() => _petaSiap = true);
    }
  }

  void _tanganiPesanJs(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['type'] == 'leaflet_pin_moved') {
        final lat = (decoded['lat'] as num).toDouble();
        final lng = (decoded['lng'] as num).toDouble();
        widget.onLokasiDipilih(lat, lng);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) => Container(
        height: widget.tinggi,
        width: double.infinity,
        decoration: BoxDecoration(
          color: TemaAplikasi.surfaceContainerLow,
          border: Border.all(color: TemaAplikasi.borderGray),
        ),
        child: Stack(
          children: [
            Positioned.fill(child: _bangunKontenPeta()),
            if (!_petaSiap)
              const Positioned.fill(
                child: ColoredBox(
                  color: Color(0xCCFFFFFF),
                  child: Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                ),
              ),
            if (widget.onKlikGps != null)
              Positioned(
                top: 10,
                right: 10,
                child: Material(
                  color: TemaAplikasi.surfaceWhite,
                  elevation: 2,
                  child: InkWell(
                    onTap: widget.sedangMemuatGps ? null : widget.onKlikGps,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: TemaAplikasi.borderGray),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (widget.sedangMemuatGps)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: TemaAplikasi.primary,
                              ),
                            )
                          else
                            const Icon(
                              Icons.my_location_rounded,
                              size: 16,
                              color: TemaAplikasi.primary,
                            ),
                          const SizedBox(width: 6),
                          Text(
                            widget.sedangMemuatGps ? 'Mencari...' : 'GPS Saya',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: TemaAplikasi.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _bangunKontenPeta() {
    if (kIsWeb) {
      return buildLeafletWebView(
        htmlContent: _buatHtmlLeaflet(
          widget.latitudeAwal,
          widget.longitudeAwal,
        ),
        viewKey: _webViewKey,
        onPinMoved: widget.onLokasiDipilih,
        onControllerReady: (flyToFn) {
          widget.pengendali?._pasang(flyToFn);
        },
      );
    }

    if (Platform.isWindows) {
      if (_windowsSiap && _windowsController != null) {
        return win_wv.Webview(_windowsController!);
      }
      return const Center(
        child: Text(
          'Memuat peta Leaflet...',
          style: TextStyle(fontSize: 12, color: TemaAplikasi.secondary),
        ),
      );
    }

    if (_mobileController != null) {
      // Peta berada di dalam ListView: tanpa ini geseran vertikal direbut
      // oleh daftar sehingga peta tidak bisa digeser ke atas/bawah.
      return WebViewWidget(
        controller: _mobileController!,
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
        },
      );
    }

    return const SizedBox.shrink();
  }
}
