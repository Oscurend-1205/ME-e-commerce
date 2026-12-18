import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show Factory, kIsWeb;
import 'package:flutter/gestures.dart'
    show EagerGestureRecognizer, OneSequenceGestureRecognizer;
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_windows/webview_windows.dart' as win_wv;

import '../models/pesanan.dart';
import '../services/pengendali_tampilan.dart';
import 'peta_leaflet_helper.dart';

class PengendaliPetaRute {
  VoidCallback? _recenterCallback;
  void Function(bool gelap)? _temaCallback;

  void recenter() => _recenterCallback?.call();

  void aturTemaGelap(bool gelap) => _temaCallback?.call(gelap);

  void _pasang({
    required VoidCallback recenter,
    required void Function(bool gelap) tema,
  }) {
    _recenterCallback = recenter;
    _temaCallback = tema;
  }
}

/// Peta rute pengiriman interaktif (Leaflet + CartoDB Dark Matter / Voyager)
/// dengan garis jalur oranye, titik asal/tujuan, dan ikon truk ber-tooltip.
class PetaRutePengirimanWidget extends StatefulWidget {
  final double latAsal;
  final double lngAsal;
  final double latTujuan;
  final double lngTujuan;
  final String labelAsal;
  final String labelTujuan;
  final String labelTruk;

  /// Progres pengiriman 0.0 (asal) .. 1.0 (tujuan)
  final double progres;
  final List<TitikPemberhentian> titikPemberhentian;
  final int indeksAktif;
  final PengendaliPetaRute? pengendali;

  const PetaRutePengirimanWidget({
    super.key,
    required this.latAsal,
    required this.lngAsal,
    required this.latTujuan,
    required this.lngTujuan,
    required this.labelAsal,
    required this.labelTujuan,
    required this.labelTruk,
    required this.progres,
    this.titikPemberhentian = const [],
    this.indeksAktif = 0,
    this.pengendali,
  });

  @override
  State<PetaRutePengirimanWidget> createState() =>
      _PetaRutePengirimanWidgetState();
}

class _PetaRutePengirimanWidgetState extends State<PetaRutePengirimanWidget> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  WebViewController? _mobileController;
  win_wv.WebviewController? _windowsController;
  bool _windowsSiap = false;
  bool _petaSiap = false;
  late final String _webViewKey;

  @override
  void initState() {
    super.initState();
    _webViewKey = 'rute_${DateTime.now().microsecondsSinceEpoch}';
    _inisialisasiPeta();
  }

  @override
  void dispose() {
    _tampilan.dispose();
    _windowsController?.dispose();
    super.dispose();
  }

  String _buatHtmlPeta() {
    final asalLabel = jsonEncode(widget.labelAsal);
    final tujuanLabel = jsonEncode(widget.labelTujuan);
    final trukLabel = jsonEncode(widget.labelTruk);
    final progres = widget.progres.clamp(0.0, 1.0);
    final titikJson = jsonEncode(
      widget.titikPemberhentian
          .map((t) => {'nama': t.nama, 'lat': t.lat, 'lng': t.lng})
          .toList(),
    );
    final indeksAktif = widget.indeksAktif;

    return '''
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="utf-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
  <style>
    html, body, #map {
      margin: 0;
      padding: 0;
      width: 100%;
      height: 100%;
      background: #0F1E33;
      overflow: hidden;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    }
    .leaflet-control-attribution { display: none !important; }
    .peta-gelap .leaflet-tile-pane {
      filter: invert(100%) hue-rotate(195deg) brightness(88%) contrast(95%) saturate(75%);
    }
    .dot-asal {
      width: 14px;
      height: 14px;
      background: #EE4D2D;
      border: 3px solid #FFFFFF;
      border-radius: 50%;
      box-shadow: 0 2px 6px rgba(0,0,0,0.45);
    }
    .pin-tujuan {
      display: flex;
      flex-direction: column;
      align-items: center;
    }
    .truk-wrap {
      position: relative;
      display: flex;
      flex-direction: column;
      align-items: center;
    }
    .truk-tooltip {
      background: #FFFFFF;
      color: #EE4D2D;
      font-size: 11px;
      font-weight: 700;
      padding: 4px 9px;
      border-radius: 6px;
      white-space: nowrap;
      box-shadow: 0 3px 10px rgba(0,0,0,0.35);
      margin-bottom: 5px;
      position: relative;
    }
    .truk-tooltip::after {
      content: '';
      position: absolute;
      bottom: -5px;
      left: 50%;
      transform: translateX(-50%);
      border-width: 5px 5px 0 5px;
      border-style: solid;
      border-color: #FFFFFF transparent transparent transparent;
    }
    .truk-ikon {
      width: 30px;
      height: 30px;
      border-radius: 50%;
      background: #EE4D2D;
      border: 2.5px solid #FFFFFF;
      display: flex;
      align-items: center;
      justify-content: center;
      box-shadow: 0 3px 10px rgba(238,77,45,0.55);
      animation: trukPulse 2s ease-in-out infinite;
    }
    @keyframes trukPulse {
      0%, 100% { transform: scale(1); }
      50% { transform: scale(1.07); }
    }
    .kontrol-peta {
      position: absolute;
      right: 14px;
      top: 14px;
      z-index: 1000;
      display: flex;
      flex-direction: column;
      gap: 8px;
    }
    .btn-peta {
      width: 40px;
      height: 40px;
      border-radius: 50%;
      border: none;
      background: #FFFFFF;
      color: #222222;
      display: flex;
      align-items: center;
      justify-content: center;
      box-shadow: 0 2px 8px rgba(0,0,0,0.3);
      cursor: pointer;
      padding: 0;
    }
    .btn-peta:active {
      transform: scale(0.94);
    }
  </style>
</head>
<body>
  <div id="map"></div>
  <div class="kontrol-peta">
    <button type="button" class="btn-peta" id="btnTema" title="Ganti Tema Peta" onclick="toggleTema()">
      <svg id="ikonTema" width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <circle cx="12" cy="12" r="4"></circle>
        <path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"></path>
      </svg>
    </button>
    <button type="button" class="btn-peta" title="Pusatkan Rute" onclick="recenterRute()">
      <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
        <circle cx="12" cy="12" r="3"></circle>
        <path d="M12 2v3M12 19v3M2 12h3M19 12h3"></path>
        <circle cx="12" cy="12" r="7"></circle>
      </svg>
    </button>
  </div>
  <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>
  <script>
    const asal = [${widget.latAsal}, ${widget.lngAsal}];
    const tujuan = [${widget.latTujuan}, ${widget.lngTujuan}];
    const progres = $progres;
    const labelAsal = $asalLabel;
    const labelTujuan = $tujuanLabel;
    const labelTruk = $trukLabel;
    const titikRute = $titikJson;
    const indeksAktif = $indeksAktif;

    const map = L.map('map', {
      zoomControl: false,
      attributionControl: false,
      dragging: true,
      touchZoom: true,
      tap: true
    });

    const osmLayer = L.tileLayer('https://tile.openstreetmap.org/{z}/{x}/{y}.png', {
      maxZoom: 19
    }).addTo(map);

    let temaGelap = true;
    document.getElementById('map').classList.add('peta-gelap');

    window.aturTemaGelap = function(gelap) {
      temaGelap = !!gelap;
      const el = document.getElementById('map');
      const ikon = document.getElementById('ikonTema');
      if (temaGelap) {
        el.classList.add('peta-gelap');
        document.body.style.background = '#0F1E33';
        if (ikon) {
          ikon.innerHTML = '<circle cx="12" cy="12" r="4"></circle><path d="M12 2v2M12 20v2M4.93 4.93l1.41 1.41M17.66 17.66l1.41 1.41M2 12h2M20 12h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"></path>';
        }
      } else {
        el.classList.remove('peta-gelap');
        document.body.style.background = '#F4F1EA';
        if (ikon) {
          ikon.innerHTML = '<path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"></path>';
        }
      }
    };

    window.toggleTema = function() {
      window.aturTemaGelap(!temaGelap);
    };

    const ikonAsal = L.divIcon({
      className: '',
      html: '<div class="dot-asal"></div>',
      iconSize: [14, 14],
      iconAnchor: [7, 7]
    });

    const ikonTujuan = L.divIcon({
      className: '',
      html: `<div class="pin-tujuan">
        <svg width="26" height="34" viewBox="0 0 24 32" fill="none" xmlns="http://www.w3.org/2000/svg">
          <path d="M12 0C5.37 0 0 5.37 0 12C0 21 12 32 12 32C12 32 24 21 24 12C24 5.37 18.63 0 12 0Z" fill="#EE4D2D"/>
          <circle cx="12" cy="12" r="4.5" fill="#FFFFFF"/>
        </svg>
      </div>`,
      iconSize: [26, 34],
      iconAnchor: [13, 34]
    });

    L.marker(asal, { icon: ikonAsal }).addTo(map).bindPopup(labelAsal);
    L.marker(tujuan, { icon: ikonTujuan }).addTo(map).bindPopup(labelTujuan);

    let routeBounds = L.latLngBounds([asal, tujuan]);

    function gambarRuteDanTruk(coords) {
      L.polyline(coords, { color: '#FF784E', weight: 8, opacity: 0.28 }).addTo(map);
      const garis = L.polyline(coords, { color: '#EE4D2D', weight: 4, opacity: 0.95 }).addTo(map);

      if (titikRute.length >= 2) {
        titikRute.forEach((t, idx) => {
          if (idx > 0 && idx < titikRute.length - 1) {
            const sudah = idx <= indeksAktif;
            L.circleMarker([t.lat, t.lng], {
              radius: 5,
              color: '#FFFFFF',
              weight: 2,
              fillColor: sudah ? '#00887A' : '#94A3B8',
              fillOpacity: 1
            }).addTo(map).bindPopup(t.nama);
          }
        });
      }

      const idxTruk = Math.min(
        coords.length - 1,
        Math.max(0, Math.round((coords.length - 1) * progres))
      );
      const posTruk = (titikRute.length >= 2 && titikRute[indeksAktif])
        ? [titikRute[indeksAktif].lat, titikRute[indeksAktif].lng]
        : coords[idxTruk];

      const ikonTruk = L.divIcon({
        className: '',
        html: `<div class="truk-wrap">
          <div class="truk-tooltip">\${labelTruk}</div>
          <div class="truk-ikon">
            <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
              <rect x="1" y="3" width="15" height="13" rx="2"></rect>
              <polygon points="16 8 20 8 23 11 23 16 16 16 16 8"></polygon>
              <circle cx="5.5" cy="18.5" r="2.5"></circle>
              <circle cx="18.5" cy="18.5" r="2.5"></circle>
            </svg>
          </div>
        </div>`,
        iconSize: [140, 62],
        iconAnchor: [70, 47]
      });

      L.marker(posTruk, { icon: ikonTruk, zIndexOffset: 500 }).addTo(map);
      routeBounds = garis.getBounds().pad(0.22);
      map.fitBounds(routeBounds);
    }

    function buatKurvaHalus(a, b) {
      const pts = [];
      const steps = 40;
      const midLat = (a[0] + b[0]) / 2 + 0.18;
      const midLng = (a[1] + b[1]) / 2;
      for (let i = 0; i <= steps; i++) {
        const t = i / steps;
        const lat = (1 - t) * (1 - t) * a[0] + 2 * (1 - t) * t * midLat + t * t * b[0];
        const lng = (1 - t) * (1 - t) * a[1] + 2 * (1 - t) * t * midLng + t * t * b[1];
        pts.push([lat, lng]);
      }
      return pts;
    }

    window.recenterRute = function() {
      map.fitBounds(routeBounds, { animate: true });
    };

    if (titikRute.length >= 2) {
      const waypoints = titikRute.map(t => t.lng + ',' + t.lat).join(';');
      const osrmMulti = 'https://router.project-osrm.org/route/v1/driving/' + waypoints + '?overview=full&geometries=geojson';
      fetch(osrmMulti)
        .then(r => r.json())
        .then(data => {
          if (data && data.routes && data.routes[0] && data.routes[0].geometry) {
            const coords = data.routes[0].geometry.coordinates.map(c => [c[1], c[0]]);
            gambarRuteDanTruk(coords);
          } else {
            gambarRuteDanTruk(titikRute.map(t => [t.lat, t.lng]));
          }
        })
        .catch(() => {
          gambarRuteDanTruk(titikRute.map(t => [t.lat, t.lng]));
        });
    } else {
      const osrmUrl = `https://router.project-osrm.org/route/v1/driving/\${asal[1]},\${asal[0]};\${tujuan[1]},\${tujuan[0]}?overview=full&geometries=geojson`;
      fetch(osrmUrl)
        .then(r => r.json())
        .then(data => {
          if (data && data.routes && data.routes[0] && data.routes[0].geometry) {
            const coords = data.routes[0].geometry.coordinates.map(c => [c[1], c[0]]);
            gambarRuteDanTruk(coords);
          } else {
            gambarRuteDanTruk(buatKurvaHalus(asal, tujuan));
          }
        })
        .catch(() => {
          gambarRuteDanTruk(buatKurvaHalus(asal, tujuan));
        });
    }
  </script>
</body>
</html>
''';
  }

  Future<void> _inisialisasiPeta() async {
    final html = _buatHtmlPeta();

    if (kIsWeb) {
      _tampilan.perbarui(() => _petaSiap = true);
      return;
    }

    if (Platform.isWindows) {
      final ctrl = win_wv.WebviewController();
      try {
        await ctrl.initialize();
        await ctrl.loadStringContent(html);
        if (!mounted) return;
        _windowsController = ctrl;
        widget.pengendali?._pasang(
          recenter: () => ctrl.executeScript('window.recenterRute();'),
          tema: (gelap) => ctrl.executeScript('window.aturTemaGelap($gelap);'),
        );
        _tampilan.perbarui(() {
          _windowsSiap = true;
          _petaSiap = true;
        });
      } catch (_) {
        if (mounted) _tampilan.perbarui(() => _petaSiap = true);
      }
      return;
    }

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) _tampilan.perbarui(() => _petaSiap = true);
          },
        ),
      )
      ..loadHtmlString(html);

    _mobileController = controller;
    widget.pengendali?._pasang(
      recenter: () => controller.runJavaScript('window.recenterRute();'),
      tema: (gelap) =>
          controller.runJavaScript('window.aturTemaGelap($gelap);'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) => Stack(
        children: [
          Positioned.fill(child: _bangunKontenPeta()),
          if (!_petaSiap)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0xFF0F1E33),
                child: Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFFEE4D2D),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bangunKontenPeta() {
    if (kIsWeb) {
      return buildLeafletWebView(
        htmlContent: _buatHtmlPeta(),
        viewKey: _webViewKey,
        onPinMoved: (_, _) {},
        onControllerReady: (_) {},
      );
    }
    if (Platform.isWindows) {
      if (!_windowsSiap || _windowsController == null) {
        return const ColoredBox(color: Color(0xFF0F1E33));
      }
      return win_wv.Webview(_windowsController!);
    }
    if (_mobileController == null) {
      return const ColoredBox(color: Color(0xFF0F1E33));
    }
    return WebViewWidget(
      controller: _mobileController!,
      gestureRecognizers: const <Factory<OneSequenceGestureRecognizer>>{
        Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
      },
    );
  }
}
