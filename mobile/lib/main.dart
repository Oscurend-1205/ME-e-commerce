import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'constants.dart';
import 'screens/halaman_akun.dart';
import 'screens/halaman_beranda.dart';
import 'screens/halaman_chat.dart';
import 'screens/halaman_katalog.dart';
import 'screens/halaman_riwayat_pesanan.dart';
import 'screens/halaman_splash_animasi.dart';
import 'services/basis_data_lokal.dart';
import 'services/layanan_fcm.dart';
import 'services/layanan_notifikasi.dart';
import 'services/pengendali_tampilan.dart';
import 'services/state_katalog.dart';
import 'services/state_offline.dart';
import 'services/state_pengguna.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Konstan.inisialisasiJaringanOtomatis();
  // Pulihkan sesi login tersimpan agar keranjang & pesanan tetap utuh
  // setelah aplikasi ditutup dan dibuka kembali.
  await StatePengguna.muatSesiTersimpan();
  await LayananNotifikasi.inisialisasi();
  await LayananFcm.inisialisasi();
  runApp(const AplikasiME());
}

class AplikasiME extends StatelessWidget {
  const AplikasiME({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => StateKatalog()),
        ChangeNotifierProvider(create: (_) => StateOffline()..inisialisasi()),
      ],
      child: MaterialApp(
        title: 'ME',
        theme: TemaAplikasi.tema,
        debugShowCheckedModeBanner: false,
        home: const HalamanSplashAnimasi(),
      ),
    );
  }
}

class HalamanUtamaNavigasi extends StatefulWidget {
  const HalamanUtamaNavigasi({super.key});

  @override
  State<HalamanUtamaNavigasi> createState() => _HalamanUtamaNavigasiState();
}

class _HalamanUtamaNavigasiState extends State<HalamanUtamaNavigasi>
    with WidgetsBindingObserver {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  int _indeksAktif = 0;
  String? _storyAwalJelajah;

  // Tab baru dibangun saat pertama kali dibuka (lazy), lalu dipertahankan
  // oleh IndexedStack. Dengan begitu startup tidak memuat 4 layar sekaligus.
  final Set<int> _tabSudahDibuka = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    LayananNotifikasi.peristiwaKetukan.addListener(_bukaPesananSaatNotifikasi);
    StatePengguna.sinkronkanKeranjang();
    // Aplikasi dibuka dari notifikasi push (cold start): tangani sekali.
    WidgetsBinding.instance.addPostFrameCallback((_) => _bukaPesananSaatNotifikasi());
  }

  void _bukaPesananSaatNotifikasi() {
    if (!mounted) return;
    if (LayananNotifikasi.peristiwaKetukan.value == 'chat') {
      LayananNotifikasi.peristiwaKetukan.value = null;
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const HalamanChat()),
      );
      return;
    }
    if (LayananNotifikasi.peristiwaKetukan.value != 'pesanan') {
      return;
    }
    _tampilan.perbarui(() {
      _indeksAktif = 2;
      _tabSudahDibuka.add(2);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      LayananNotifikasi.periksaSekarang();
    }
  }

  @override
  void dispose() {
    _tampilan.dispose();
    WidgetsBinding.instance.removeObserver(this);
    LayananNotifikasi.peristiwaKetukan.removeListener(
      _bukaPesananSaatNotifikasi,
    );
    super.dispose();
  }

  void _pindahKeTab(int indeks, [String? story]) {
    _tampilan.perbarui(() {
      _indeksAktif = indeks;
      _tabSudahDibuka.add(indeks);
      if (story != null) {
        _storyAwalJelajah = story;
      }
    });
  }

  Widget _bangunHalaman(int indeks) {
    if (!_tabSudahDibuka.contains(indeks)) return const SizedBox.shrink();
    switch (indeks) {
      case 0:
        return HalamanBeranda(onPindahTab: _pindahKeTab);
      case 1:
        return HalamanKatalog(
          modeJelajah: true,
          storyAwal: _storyAwalJelajah,
          onPindahTab: _pindahKeTab,
        );
      case 2:
        return const HalamanRiwayatPesanan();
      default:
        return const HalamanAkun();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) => Scaffold(
      body: Column(
        children: [
          // Penanda data dari cache SQLite saat server tidak terjangkau.
          ValueListenableBuilder<bool>(
            valueListenable: BasisDataLokal.dataDariCacheNotifier,
            builder: (context, offline, _) => offline
                ? Container(
                    width: double.infinity,
                    color: TemaAplikasi.primary,
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 4,
                      bottom: 4,
                    ),
                    child: const Text(
                      'MODE OFFLINE — MENAMPILKAN DATA TERSIMPAN',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: TemaAplikasi.onPrimary,
                        fontSize: 12,
                        letterSpacing: 1.2,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            // Saat banner offline tampil, inset status bar sudah dipakai banner.
            child: ValueListenableBuilder<bool>(
              valueListenable: BasisDataLokal.dataDariCacheNotifier,
              builder: (context, offline, child) => MediaQuery.removePadding(
                context: context,
                removeTop: offline,
                child: child!,
              ),
              child: IndexedStack(
                index: _indeksAktif,
                children: List.generate(4, _bangunHalaman),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: TemaAplikasi.surfaceWhite,
          border: Border(
            top: BorderSide(color: TemaAplikasi.borderGray, width: 0.8),
          ),
          boxShadow: [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 8,
              offset: Offset(0, -1),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _bangunItemTab(
                  indeks: 0,
                  ikonAktif: Icons.home,
                  ikonTidakAktif: Icons.home_outlined,
                  label: 'BERANDA',
                ),
                _bangunItemTab(
                  indeks: 1,
                  ikonAktif: Icons.explore,
                  ikonTidakAktif: Icons.explore_outlined,
                  label: 'JELAJAH',
                ),
                _bangunItemTab(
                  indeks: 2,
                  ikonAktif: Icons.receipt_long,
                  ikonTidakAktif: Icons.receipt_long_outlined,
                  label: 'PESANAN',
                ),
                _bangunItemTab(
                  indeks: 3,
                  ikonAktif: Icons.person,
                  ikonTidakAktif: Icons.person_outline,
                  label: 'AKUN',
                  pakaiAvatar: true,
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _bangunItemTab({
    required int indeks,
    required IconData ikonAktif,
    required IconData ikonTidakAktif,
    required String label,
    bool pakaiAvatar = false,
  }) {
    final isAktif = _indeksAktif == indeks;

    return Expanded(
      child: InkWell(
        onTap: () {
          _tampilan.perbarui(() {
            _indeksAktif = indeks;
            _tabSudahDibuka.add(indeks);
          });
        },
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        child: SizedBox(
          height: 64,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
              // Ikon atau Micro Avatar (hanya tampilkan foto jika sudah login)
              if (pakaiAvatar &&
                  isAktif &&
                  StatePengguna.isLoggedInNotifier.value)
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: TemaAplikasi.primary, width: 1.2),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ValueListenableBuilder<String>(
                    valueListenable: StatePengguna.fotoProfilNotifier,
                    builder: (context, foto, _) {
                      return Image.network(
                        Konstan.urlAbsolut(foto),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: TemaAplikasi.primary,
                          child: Center(
                            child: Text(
                              StatePengguna.namaUserNotifier.value.isNotEmpty
                                  ? StatePengguna.namaUserNotifier.value[0].toUpperCase()
                                  : 'M',
                              style: const TextStyle(
                                color: TemaAplikasi.onPrimary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                height: 1.0,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                )
              else
                Icon(
                  isAktif ? ikonAktif : ikonTidakAktif,
                  size: 22,
                  color: isAktif
                      ? TemaAplikasi.primary
                      : TemaAplikasi.mutedGray,
                ),
              const SizedBox(height: 3),
              // Label (font-label-sm uppercase tracking-widest)
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: isAktif ? FontWeight.w700 : FontWeight.w500,
                  color: isAktif
                      ? TemaAplikasi.primary
                      : TemaAplikasi.mutedGray,
                ),
              ),
              const SizedBox(height: 2),
              // Titik Indikator 2x6px Aktif (Sesuai State 2A di cek-navbar.html)
              Container(
                width: 6,
                height: 2,
                decoration: BoxDecoration(
                  color: isAktif ? TemaAplikasi.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
