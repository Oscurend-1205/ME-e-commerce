import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'constants.dart';
import 'fitur/akun/presentation/halaman_akun.dart';
import 'fitur/beranda/presentation/halaman_beranda.dart';
import 'fitur/chat/presentation/halaman_chat.dart';
import 'fitur/katalog/presentation/halaman_katalog.dart';
import 'fitur/riwayat_pesanan/presentation/halaman_riwayat_pesanan.dart';
import 'screens/halaman_splash_animasi.dart';
import 'services/basis_data_lokal.dart';
import 'services/layanan_fcm.dart';
import 'services/layanan_notifikasi.dart';
import 'services/pengendali_tampilan.dart';
import 'services/state_katalog.dart';
import 'services/state_offline.dart';
import 'services/state_pengguna.dart';
import 'theme.dart';
import 'widgets/navbar_bawah.dart';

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
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _bukaPesananSaatNotifikasi(),
    );
  }

  void _bukaPesananSaatNotifikasi() {
    if (!mounted) return;
    if (LayananNotifikasi.peristiwaKetukan.value == 'chat') {
      LayananNotifikasi.peristiwaKetukan.value = null;
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const HalamanChat()));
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
      builder: (context, _) {
        final papanKetikTerbuka = MediaQuery.viewInsetsOf(context).bottom > 0;
        // Navbar menyembul keluar garis, jadi dipasang sebagai lapisan di atas isi
        // halaman. Isi diberi padding bawah setinggi bar agar tak tertutup.
        final jarakBawah = papanKetikTerbuka
            ? 0.0
            : NavbarBawah.tinggiBar + MediaQuery.paddingOf(context).bottom;
        return Scaffold(
          body: Stack(
            children: [
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.only(bottom: jarakBawah),
                  child: MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: Column(
                      children: [
                        // Penanda data dari cache SQLite saat server tidak terjangkau.
                        ListenableBuilder(
                          listenable: Listenable.merge([
                            BasisDataLokal.dataDariCacheNotifier,
                            BasisDataLokal.jumlahAntreanNotifier,
                          ]),
                          builder: (context, _) {
                            final offline =
                                BasisDataLokal.dataDariCacheNotifier.value;
                            final antrean =
                                BasisDataLokal.jumlahAntreanNotifier.value;
                            if (!offline && antrean == 0) {
                              return const SizedBox.shrink();
                            }
                            final teks = offline
                                ? (antrean > 0
                                      ? 'MODE OFFLINE — $antrean PERUBAHAN TERTUNDA'
                                      : 'MODE OFFLINE — MENAMPILKAN DATA TERSIMPAN')
                                : 'MENYINKRONKAN $antrean PERUBAHAN…';
                            return Container(
                              width: double.infinity,
                              color: TemaAplikasi.primary,
                              padding: EdgeInsets.only(
                                top: MediaQuery.of(context).padding.top + 4,
                                bottom: 4,
                              ),
                              child: Text(
                                teks,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: TemaAplikasi.onPrimary,
                                  fontSize: 12,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            );
                          },
                        ),
                        Expanded(
                          // Saat banner offline tampil, inset status bar sudah dipakai banner.
                          child: ListenableBuilder(
                            listenable: Listenable.merge([
                              BasisDataLokal.dataDariCacheNotifier,
                              BasisDataLokal.jumlahAntreanNotifier,
                            ]),
                            builder: (context, child) =>
                                MediaQuery.removePadding(
                                  context: context,
                                  removeTop:
                                      BasisDataLokal
                                          .dataDariCacheNotifier
                                          .value ||
                                      BasisDataLokal
                                              .jumlahAntreanNotifier
                                              .value >
                                          0,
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
                  ),
                ),
              ),
              // Disembunyikan saat papan ketik terbuka (seperti bottomNavigationBar biasa).
              if (!papanKetikTerbuka)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: NavbarBawah(
                    indeksAktif: _indeksAktif,
                    onPilih: _pindahKeTab,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
