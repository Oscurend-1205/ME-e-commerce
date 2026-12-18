import 'package:material_ui/material_ui.dart';

import '../../../services/state_pengguna.dart';
import '../../../theme.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/foto_dummy.dart';
import '../../../widgets/komponen_header.dart';
import '../../../widgets/latar_video.dart';
import '../../alamat/presentation/halaman_buku_alamat.dart';
import '../../auth/presentation/halaman_login.dart';
import '../../bukti_transaksi/presentation/halaman_bukti_transaksi.dart';
import '../../favorit/presentation/halaman_favorit.dart';
import '../../me_pay/data/me_pay_repository_impl.dart';
import '../../me_pay/domain/me_pay_repository.dart';
import '../../me_pay/presentation/kartu_me_pay_ringkas.dart';
import '../../metode_pembayaran/presentation/halaman_metode_pembayaran.dart';
import '../../riwayat_pesanan/presentation/halaman_riwayat_pesanan.dart';
import '../data/akun_repository_impl.dart';
import '../data/penyedia_foto_plugin.dart';
import '../domain/akun_repository.dart';
import '../domain/aturan_profil.dart';
import '../domain/penyedia_foto.dart';
import '../domain/usecases/hapus_akun.dart';
import '../domain/usecases/keluar_akun.dart';
import '../domain/usecases/ubah_foto_profil.dart';
import 'akun_controller.dart';
import 'dialog_hapus_akun.dart';
import 'lembar_edit_profil.dart';
import 'lembar_foto_profil.dart';

class HalamanAkun extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final AkunRepository repositori;
  final PenyediaFoto penyediaFoto;

  /// Sumber data kartu saldo ME Pay di kontainer hak istimewa.
  final MePayRepository mePay;

  const HalamanAkun({
    super.key,
    this.repositori = const AkunRepositoryImpl(),
    this.penyediaFoto = const PenyediaFotoPlugin(),
    this.mePay = const MePayRepositoryImpl(),
  });

  @override
  State<HalamanAkun> createState() => _HalamanAkunState();
}

class _HalamanAkunState extends State<HalamanAkun> {
  late final AkunController _c = AkunController(
    keluar: KeluarAkun(widget.repositori),
    ubahFoto: UbahFotoProfil(widget.repositori, widget.penyediaFoto),
    bukaPengaturan: widget.penyediaFoto.bukaPengaturan,
    akhiriSesiLokal: StatePengguna.setLoggedOut,
    sinkronkanKeranjang: StatePengguna.sinkronkanKeranjang,
    setFoto: (url) => StatePengguna.fotoProfilNotifier.value = url,
    setNama: StatePengguna.perbaruiNama,
    setEmail: (email) => StatePengguna.emailUserNotifier.value = email,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _logout() async {
    final pesan = await _c.keluar();
    if (pesan != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(pesan),
          backgroundColor: TemaAplikasi.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Dialog konfirmasi hapus akun: wajib mengetik password.
  /// Dialog tetap terbuka bila server menolak (password salah / pesanan berjalan).
  Future<void> _konfirmasiHapusAkun() async {
    final dihapus = await tampilkanDialogHapusAkun(
      context,
      hapus: HapusAkun(widget.repositori),
    );

    if (dihapus == true) {
      _c.setelahAkunDihapus();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun Anda telah dihapus.'),
            backgroundColor: TemaAplikasi.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _keHalamanLogin() async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
    );
    if (berhasil == true && mounted) {
      _c.setelahMasuk();
    }
  }

  Future<void> _bukaLoginDanLanjut(Widget halamanTujuan) async {
    final berhasil = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const HalamanLogin()),
    );
    if (berhasil != true || !mounted) return;

    await _c.setelahMasuk();

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => halamanTujuan),
    );
  }

  /// Buka [halaman]; belum login → login dulu, lalu lanjut ke [halaman].
  void _bukaDenganLogin(bool isLoggedIn, Widget halaman) {
    if (!isLoggedIn) {
      _bukaLoginDanLanjut(halaman);
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => halaman));
  }

  void _tampilkanPesan(PesanAkun pesan) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan.teks),
        backgroundColor: switch (pesan.jenis) {
          JenisPesanAkun.netral => null,
          JenisPesanAkun.sukses => TemaAplikasi.successColor,
          JenisPesanAkun.galat => TemaAplikasi.errorColor,
        },
        action: pesan.denganAksiPengaturan
            ? SnackBarAction(
                label: 'Pengaturan',
                onPressed: () => _c.bukaPengaturan(),
              )
            : null,
      ),
    );
  }

  void _ubahFoto(SumberFoto sumber) =>
      _c.ubahFoto(sumber, saatPesan: _tampilkanPesan);

  void _tampilkanPemilihAvatar() {
    tampilkanPemilihAvatar(
      context,
      onLihat: () =>
          tampilkanPreviewFoto(context, StatePengguna.fotoProfilNotifier.value),
      onPilihSumber: _ubahFoto,
    );
  }

  void _tampilkanEditProfil() {
    tampilkanEditProfil(
      context,
      namaAwal: StatePengguna.namaUserNotifier.value,
      emailAwal: StatePengguna.emailUserNotifier.value,
      onPilihSumber: _ubahFoto,
      onSimpan: (nama, email) {
        _c.simpanProfil(nama, email);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profil berhasil diperbarui.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.background, AppColors.surface],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/logo.png',
                      height: 28,
                      fit: BoxFit.contain,
                    ),
                    const SizedBox(width: AppSpace.s12),
                    const Expanded(
                      child: Text(
                        'Akun',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.h2,
                      ),
                    ),
                    const TombolNotifikasiHeader(),
                    const TombolChatHeader(),
                    const TombolTasHeader(tanpaLatarLingkaran: true),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(bottom: AppSpace.bawah),
                  child: ValueListenableBuilder<bool>(
                    valueListenable: StatePengguna.isLoggedInNotifier,
                    builder: (context, isLoggedIn, _) => _bangunIsi(isLoggedIn),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bangunIsi(bool isLoggedIn) {
    return Column(
      children: [
        _bangunRingkasanProfil(isLoggedIn),
        _KartuKeanggotaan(mePay: widget.mePay),
        _GrupPengaturan(
          judul: 'Pesanan & Transaksi',
          items: [
            _ItemDaftar(
              icon: Icons.local_mall_outlined,
              label: 'Riwayat Pesanan & Pelacakan',
              badge: '1 Aktif',
              onTap: () =>
                  _bukaDenganLogin(isLoggedIn, const HalamanRiwayatPesanan()),
            ),
            _ItemDaftar(
              icon: Icons.favorite_border_rounded,
              label: 'Favorit',
              badge: StatePengguna.wishlistNotifier.value.isEmpty
                  ? ''
                  : '${StatePengguna.wishlistNotifier.value.length} produk',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const HalamanFavorit()),
              ),
            ),
            _ItemDaftar(
              icon: Icons.receipt_long_outlined,
              label: 'Faktur & Bukti Transaksi',
              onTap: () =>
                  _bukaDenganLogin(isLoggedIn, const HalamanBuktiTransaksi()),
            ),
          ],
        ),
        _GrupPengaturan(
          judul: 'Preferensi & Pengaturan',
          items: [
            _ItemDaftar(
              icon: Icons.location_on_outlined,
              label: 'Alamat Pengiriman',
              trailingText: isLoggedIn ? '' : 'Perlu Login',
              onTap: () =>
                  _bukaDenganLogin(isLoggedIn, const HalamanBukuAlamat()),
            ),
            _ItemDaftar(
              key: const ValueKey('metode_pembayaran_item'),
              icon: Icons.credit_card_outlined,
              label: 'Metode Pembayaran',
              trailingText: isLoggedIn ? '' : 'Perlu Login',
              onTap: () =>
                  _bukaDenganLogin(isLoggedIn, const HalamanMetodePembayaran()),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
          child: !isLoggedIn
              ? const SizedBox.shrink()
              : Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        onPressed: _logout,
                        style: TextButton.styleFrom(
                          backgroundColor: TemaAplikasi.surfaceContainerLow,
                          foregroundColor: TemaAplikasi.errorColor,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: const Text(
                          'KELUAR DARI AKUN',
                          style: TextStyle(
                            fontSize: 12,
                            letterSpacing: 1.6,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      key: const Key('tombol_hapus_akun'),
                      onPressed: _konfirmasiHapusAkun,
                      style: TextButton.styleFrom(
                        foregroundColor: TemaAplikasi.secondary,
                      ),
                      child: const Text(
                        'Hapus akun secara permanen',
                        style: TextStyle(
                          fontSize: 12,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 10),
        const Text(
          'ME ATELIER',
          style: TextStyle(
            fontSize: 12,
            letterSpacing: 2.5,
            fontWeight: FontWeight.w600,
            color: TemaAplikasi.mutedGray,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'ME Atelier Mobile App v2.0 • Malang',
          style: TextStyle(fontSize: 12, color: TemaAplikasi.secondary),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  /// Video fashion show di belakang foto profil (tanpa lapisan warna).
  Widget _bangunLatarProfil() {
    return const LatarVideo(
      aset: 'assets/videos/video-bg.mp4',
      cadangan: ColoredBox(color: TemaAplikasi.surfaceContainerLow),
    );
  }

  /// Bayangan lembut agar teks putih tetap kontras di atas video yang terang.
  static const List<Shadow> _bayanganTeksProfil = [
    Shadow(color: Color(0x99000000), blurRadius: 8, offset: Offset(0, 1)),
    Shadow(color: Color(0x66000000), blurRadius: 2, offset: Offset(0, 1)),
  ];

  Widget _bangunRingkasanProfil(bool isLoggedIn) {
    return Stack(
      children: [
        Positioned.fill(child: _bangunLatarProfil()),
        _bangunIsiProfil(isLoggedIn),
      ],
    );
  }

  Widget _bangunIsiProfil(bool isLoggedIn) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
      child: Column(
        children: [
          GestureDetector(
            onTap: isLoggedIn ? _tampilkanPemilihAvatar : _keHalamanLogin,
            child: Stack(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: TemaAplikasi.surfaceContainerHigh,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(18),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: isLoggedIn
                        ? ValueListenableBuilder<String>(
                            valueListenable: StatePengguna.fotoProfilNotifier,
                            builder: (context, fotoUrl, _) {
                              return FotoDummy.bangunGambar(
                                url: fotoUrl,
                                fit: BoxFit.cover,
                                fallbackWidget: Container(
                                  color: const Color(0xFF1D1D1D),
                                  child: Center(
                                    child: Text(
                                      AturanProfil.inisial(
                                        StatePengguna.namaUserNotifier.value,
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 38,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
                          )
                        : Container(
                            color: TemaAplikasi.surfaceContainerHigh,
                            child: const Center(
                              child: Icon(
                                Icons.person_outline_rounded,
                                size: 48,
                                color: TemaAplikasi.secondary,
                              ),
                            ),
                          ),
                  ),
                ),
                if (isLoggedIn)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: TemaAplikasi.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: const Icon(
                        Icons.photo_camera_rounded,
                        size: 16,
                        color: TemaAplikasi.onPrimary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ValueListenableBuilder<String>(
            valueListenable: StatePengguna.namaUserNotifier,
            builder: (context, nama, _) {
              return Text(
                nama,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                  color: Colors.white,
                  shadows: _bayanganTeksProfil,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          ValueListenableBuilder<String>(
            valueListenable: StatePengguna.emailUserNotifier,
            builder: (context, email, _) {
              return Text(
                email,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.5,
                  color: Colors.white,
                  shadows: _bayanganTeksProfil,
                ),
              );
            },
          ),
          const SizedBox(height: 18),
          if (isLoggedIn)
            TextButton(
              onPressed: _tampilkanEditProfil,
              style: TextButton.styleFrom(
                backgroundColor: TemaAplikasi.surfaceWhite,
                foregroundColor: TemaAplikasi.primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                side: const BorderSide(color: TemaAplikasi.borderGray),
              ),
              child: const Text(
                'EDIT PROFIL',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _keHalamanLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: TemaAplikasi.primary,
                  foregroundColor: TemaAplikasi.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'MASUK / DAFTAR',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _KartuKeanggotaan extends StatelessWidget {
  final MePayRepository mePay;

  const _KartuKeanggotaan({required this.mePay});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF1D1B1A),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: Color(0xFFE9E3DF),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Keanggotaan Eksklusif',
                      style: TextStyle(
                        fontSize: 12,
                        letterSpacing: 1.5,
                        color: Color(0xFFE9E3DF),
                      ),
                    ),
                  ],
                ),
                Text(
                  'TINGKAT TERTINGGI',
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 1.5,
                    color: Colors.white.withAlpha(200),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Hak Istimewa ME Privé Noir',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w500,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChipKeanggotaan('Akses Pratinjau Koleksi'),
                _ChipKeanggotaan('Gratis Pengiriman Express Selamanya'),
                _ChipKeanggotaan('Personal Atelier Stylist'),
              ],
            ),
            const SizedBox(height: 16),
            KartuMePayRingkas(repositori: mePay),
          ],
        ),
      ),
    );
  }
}

class _GrupPengaturan extends StatelessWidget {
  final String judul;
  final List<Widget> items;

  const _GrupPengaturan({required this.judul, required this.items});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              judul.toUpperCase(),
              style: const TextStyle(
                fontSize: 12,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
                color: TemaAplikasi.secondary,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: TemaAplikasi.surfaceWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: TemaAplikasi.borderGray),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: List.generate(items.length, (index) {
                final item = items[index];
                if (index < items.length - 1) {
                  return Column(
                    children: [
                      item,
                      const Divider(height: 1, color: TemaAplikasi.borderGray),
                    ],
                  );
                }
                return item;
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemDaftar extends StatelessWidget {
  final IconData icon;
  final String label;
  final String badge;
  final String trailingText;
  final VoidCallback? onTap;

  const _ItemDaftar({
    super.key,
    required this.icon,
    required this.label,
    this.badge = '',
    this.trailingText = '',
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? () {},
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 22, color: TemaAplikasi.secondary),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    color: TemaAplikasi.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (badge.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: TemaAplikasi.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 0.5,
                      fontWeight: FontWeight.w700,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                )
              else if (trailingText.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    trailingText,
                    style: const TextStyle(
                      fontSize: 12,
                      color: TemaAplikasi.secondary,
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: TemaAplikasi.secondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChipKeanggotaan extends StatelessWidget {
  const _ChipKeanggotaan(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.white,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
