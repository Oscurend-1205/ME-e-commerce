import 'package:material_ui/material_ui.dart';

import '../../../core/hasil.dart';
import '../../../models/chat.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_dimens.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/app_scaffold.dart';
import '../../../widgets/avatar_chat.dart';
import '../../../widgets/pill_buttons.dart';
import '../../../widgets/soft_card.dart';
import '../data/chat_repository_impl.dart';
import '../data/pemilih_berkas_chat_impl.dart';
import '../domain/chat_repository.dart';
import '../domain/pemilih_berkas_chat.dart';
import 'halaman_pilih_teman.dart';
import 'info_grup_controller.dart';

/// Info grup: daftar anggota, tambah anggota (admin) dari kontak teman, dan keluar grup.
/// Mengembalikan `true` bila pengguna keluar dari grup.
class HalamanInfoGrup extends StatefulWidget {
  final PercakapanChat percakapan;

  /// Dapat diganti (mis. di tes); bawaannya memakai layanan sungguhan.
  final ChatRepository repositori;
  final PemilihBerkasChat pemilih;

  const HalamanInfoGrup({
    super.key,
    required this.percakapan,
    this.repositori = const ChatRepositoryImpl(),
    this.pemilih = const PemilihBerkasChatImpl(),
  });

  @override
  State<HalamanInfoGrup> createState() => _HalamanInfoGrupState();
}

class _HalamanInfoGrupState extends State<HalamanInfoGrup> {
  late final InfoGrupController _c = InfoGrupController(
    grup: widget.percakapan,
    repo: widget.repositori,
    pemilih: widget.pemilih,
  );

  @override
  void initState() {
    super.initState();
    _c.mulai();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _info(String teks) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(teks)));

  Future<void> _simpanProfil({
    bool hapusFoto = false,
    bool hapusLatar = false,
  }) async {
    final pesan = await _c.simpanProfil(
      hapusFoto: hapusFoto,
      hapusLatar: hapusLatar,
    );
    if (pesan != null && mounted) _info(pesan);
  }

  Future<void> _ubahNama() async {
    final pengendali = TextEditingController(text: _c.grup.nama);
    final nama = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ubah nama grup'),
        content: TextField(
          controller: pengendali,
          autofocus: true,
          maxLength: 100,
          decoration: const InputDecoration(hintText: 'Nama grup'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('BATAL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, pengendali.text.trim()),
            child: const Text('SIMPAN'),
          ),
        ],
      ),
    );
    pengendali.dispose();
    if (nama == null || nama.isEmpty || nama == _c.grup.nama || !mounted)
      return;
    final pesan = await _c.simpanProfil(nama: nama);
    if (pesan != null && mounted) _info(pesan);
  }

  Future<void> _pilihGambar({required bool latar}) async {
    final pesan = await _c.pilihGambar(latar: latar);
    if (pesan != null && mounted) _info(pesan);
  }

  Future<void> _jadikanAdmin(ProfilChat a) async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Jadikan admin?'),
        content: Text(
          '${a.nama} akan dapat menambah anggota, admin, dan mengubah profil grup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('BATAL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('JADIKAN ADMIN'),
          ),
        ],
      ),
    );
    if (yakin != true || !mounted) return;
    final pesan = await _c.jadikanAdmin(a);
    if (pesan != null && mounted) _info(pesan);
  }

  Widget _barisProfil(
    IconData ikon,
    String label,
    VoidCallback onTap, {
    Color? warna,
  }) {
    return ListTile(
      dense: true,
      enabled: !_c.menyimpan,
      leading: Icon(ikon, size: 20, color: warna ?? AppColors.onSurface),
      title: Text(
        label,
        style: AppText.title.copyWith(fontSize: 14, color: warna),
      ),
      onTap: onTap,
    );
  }

  Widget _bangunBagianProfil() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
      child: SoftCard(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s4),
        child: Column(
          children: [
            if (_c.menyimpan) const LinearProgressIndicator(minHeight: 2),
            _barisProfil(Icons.edit_outlined, 'Ubah nama grup', _ubahNama),
            _barisProfil(
              Icons.photo_camera_outlined,
              'Ganti foto grup',
              () => _pilihGambar(latar: false),
            ),
            if (_c.grup.foto != null)
              _barisProfil(
                Icons.hide_image_outlined,
                'Hapus foto grup',
                () => _simpanProfil(hapusFoto: true),
                warna: AppColors.danger,
              ),
            _barisProfil(
              Icons.wallpaper_rounded,
              'Ganti latar grup',
              () => _pilihGambar(latar: true),
            ),
            if (_c.grup.latarUrl != null)
              _barisProfil(
                Icons.layers_clear_outlined,
                'Hapus latar grup',
                () => _simpanProfil(hapusLatar: true),
                warna: AppColors.danger,
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _tambahAnggota() async {
    final teman = await _c.muatTeman();
    if (!mounted) return;
    final hasil = await Navigator.push<PercakapanChat>(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanPilihTeman(
          teman: teman,
          grupId: _c.grup.id,
          sudahAnggota: _c.grup.anggota.map((a) => a.id).toSet(),
          repositori: widget.repositori,
        ),
      ),
    );
    if (hasil != null && mounted) _c.ganti(hasil);
  }

  Future<void> _keluar() async {
    final yakin = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Keluar dari grup?'),
        content: Text(
          'Anda tidak akan menerima pesan dari "${_c.grup.nama}" lagi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('BATAL'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('KELUAR'),
          ),
        ],
      ),
    );
    if (yakin != true) return;
    final respon = await _c.keluar();
    if (!mounted) return;
    switch (respon) {
      case Sukses():
        Navigator.pop(context, true);
      case Gagal(:final pesan):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(pesan)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _c,
      builder: (context, _) => AppScaffold(
        header: HeaderNavigasi(
          judul: 'Info grup',
          onKembali: () => Navigator.pop(context),
        ),
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            const SizedBox(height: AppSpace.s16),
            SoftCard(
              padding: const EdgeInsets.all(AppSpace.s24),
              child: Column(
                children: [
                  AvatarChat(
                    nama: _c.grup.nama,
                    foto: _c.grup.foto,
                    grup: true,
                    ukuran: 72,
                  ),
                  const SizedBox(height: AppSpace.s12),
                  Text(_c.grup.nama, style: AppText.h2.copyWith(fontSize: 20)),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    '${_c.grup.anggota.length} anggota',
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s20),
            if (_c.grup.sayaAdmin) ...[
              _bangunBagianProfil(),
              const SizedBox(height: AppSpace.s20),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
              child: Row(
                children: [
                  Text('Anggota', style: AppText.title.copyWith(fontSize: 13)),
                  const Spacer(),
                  if (_c.grup.sayaAdmin)
                    GestureDetector(
                      onTap: _tambahAnggota,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.s8,
                          vertical: AppSpace.s8,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.person_add_alt_1_rounded,
                              size: 16,
                              color: AppColors.onSurface,
                            ),
                            const SizedBox(width: AppSpace.s4),
                            Text(
                              'Tambah',
                              style: AppText.caption.copyWith(
                                color: AppColors.onSurface,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.s8),
            ..._c.grup.anggota.map(
              (a) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s8),
                  child: SoftCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s16,
                      vertical: AppSpace.s10,
                    ),
                    child: Row(
                      children: [
                        AvatarChat(nama: a.nama, foto: a.foto, ukuran: 40),
                        const SizedBox(width: AppSpace.s14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.nama,
                                style: AppText.title.copyWith(fontSize: 14),
                              ),
                              Text(a.kodeProfil, style: AppText.caption),
                            ],
                          ),
                        ),
                        if (a.peran == 'admin')
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.s8,
                              vertical: AppSpace.s4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceMuted,
                              borderRadius: AppRadius.pillAll,
                            ),
                            child: Text(
                              'ADMIN',
                              style: AppText.label.copyWith(
                                fontSize: 10,
                                color: AppColors.onSurface,
                              ),
                            ),
                          )
                        else if (_c.grup.sayaAdmin && a.id != _c.sayaId)
                          TextButton(
                            onPressed: () => _jadikanAdmin(a),
                            child: const Text('Jadikan admin'),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.layar),
              child: SecondaryPillButton(
                label: 'Keluar dari grup',
                ikon: Icons.logout_rounded,
                teksWarna: AppColors.danger,
                onPressed: _keluar,
              ),
            ),
            const SizedBox(height: AppSpace.s24),
          ],
        ),
      ),
    );
  }
}
