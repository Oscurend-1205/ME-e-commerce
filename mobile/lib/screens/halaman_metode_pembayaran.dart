import 'package:material_ui/material_ui.dart';

import '../models/metode_pembayaran.dart';
import '../services/layanan_api.dart';
import '../services/pengendali_tampilan.dart';
import '../services/state_pengguna.dart';
import '../theme.dart';
import 'halaman_login.dart';

class HalamanMetodePembayaran extends StatefulWidget {
  const HalamanMetodePembayaran({super.key});

  @override
  State<HalamanMetodePembayaran> createState() => _HalamanMetodePembayaranState();
}

class _HalamanMetodePembayaranState extends State<HalamanMetodePembayaran> {
  final PengendaliTampilan _tampilan = PengendaliTampilan();
  List<MetodePembayaran> _daftarMetode = [];
  bool _sedangMemuat = false;
  String? _pesanGalat;
  int _metodeDipilih = 0;

  @override
  void initState() {
    super.initState();
    if (StatePengguna.isLoggedInNotifier.value) {
      _muatMetodePembayaran();
    }
  }

  Future<void> _muatMetodePembayaran() async {
    _tampilan.perbarui(() {
      _sedangMemuat = true;
      _pesanGalat = null;
    });

    final respon = await LayananApi.ambilMetodePembayaran();
    if (!mounted) return;

    if (respon.berhasil && respon.data is List) {
      final list = (respon.data as List)
          .whereType<Map>()
          .map((e) => MetodePembayaran.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      _tampilan.perbarui(() {
        _daftarMetode = list;
        _sedangMemuat = false;
      });
    } else {
      _tampilan.perbarui(() {
        _sedangMemuat = false;
        _pesanGalat = respon.message.isNotEmpty
            ? respon.message
            : 'Gagal memuat metode pembayaran.';
      });
    }
  }

  Future<void> _bukaLogin() async {
    final hasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
    );
    if (hasil == true && mounted) {
      await _muatMetodePembayaran();
    }
  }

  @override
  void dispose() {
    _tampilan.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _tampilan,
      builder: (context, _) {
        final isLoggedIn = StatePengguna.isLoggedInNotifier.value;

        return Scaffold(
          backgroundColor: TemaAplikasi.surfaceBright,
          appBar: AppBar(
            automaticallyImplyLeading: false,
            backgroundColor: TemaAplikasi.surfaceWhite,
            foregroundColor: TemaAplikasi.primary,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: const Text(
              'METODE PEMBAYARAN',
              style: TextStyle(
                fontSize: 14,
                letterSpacing: 1.8,
                fontWeight: FontWeight.w700,
                color: TemaAplikasi.primary,
              ),
            ),
            leading: IconButton(
              onPressed: () => Navigator.maybePop(context),
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Kembali',
            ),
          ),
          body: SafeArea(
            child: !isLoggedIn
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: TemaAplikasi.surfaceWhite,
                          border: Border.all(color: TemaAplikasi.borderGray),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.lock_outline_rounded,
                              size: 36,
                              color: TemaAplikasi.secondary,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Masuk ke akun Anda untuk melihat metode pembayaran yang tersedia untuk akun Anda.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                color: TemaAplikasi.secondary,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 18),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: _bukaLogin,
                                child: const Text('MASUK SEKARANG'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : _sedangMemuat
                    ? const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: TemaAplikasi.primary,
                        ),
                      )
                    : _pesanGalat != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _pesanGalat!,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: TemaAplikasi.secondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  OutlinedButton(
                                    onPressed: _muatMetodePembayaran,
                                    child: const Text('COBA LAGI'),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : _daftarMetode.isEmpty
                            ? const Center(
                                child: Text(
                                  'Belum ada metode pembayaran tersedia.',
                                  style: TextStyle(
                                    color: TemaAplikasi.secondary,
                                    fontSize: 13,
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.all(16),
                                itemCount: _daftarMetode.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final metode = _daftarMetode[index];
                                  final selected = _metodeDipilih == index;
                                  return InkWell(
                                    onTap: () => _tampilan.perbarui(
                                      () => _metodeDipilih = index,
                                    ),
                                    child: Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: TemaAplikasi.surfaceWhite,
                                        border: Border.all(
                                          color: selected
                                              ? TemaAplikasi.primary
                                              : TemaAplikasi.borderGray,
                                          width: selected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            metode.kode.toLowerCase().contains(
                                                      'cod',
                                                    ) ||
                                                    metode.kode
                                                        .toLowerCase()
                                                        .contains('tunai')
                                                ? Icons.payments_outlined
                                                : Icons.credit_card_outlined,
                                            color: TemaAplikasi.primary,
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  metode.nama,
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: TemaAplikasi.primary,
                                                  ),
                                                ),
                                                if (metode.kode.isNotEmpty)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                      top: 4,
                                                    ),
                                                    child: Text(
                                                      metode.kode.toUpperCase(),
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: TemaAplikasi
                                                            .secondary,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            selected
                                                ? Icons.radio_button_checked
                                                : Icons.radio_button_off,
                                            color: selected
                                                ? TemaAplikasi.primary
                                                : TemaAplikasi.mutedGray,
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
          ),
        );
      },
    );
  }
}
