import '../../../models/chat.dart';
import '../../../models/produk.dart';

/// "14:05" untuk hari ini, "Kemarin", atau "12/03".
String formatWaktuChat(DateTime? waktu, {DateTime? sekarang}) {
  if (waktu == null) return '';
  final n = sekarang ?? DateTime.now();
  final hariIni = DateTime(n.year, n.month, n.day);
  final tanggal = DateTime(waktu.year, waktu.month, waktu.day);
  String dua(int n) => n.toString().padLeft(2, '0');
  if (tanggal == hariIni) return '${dua(waktu.hour)}:${dua(waktu.minute)}';
  if (hariIni.difference(tanggal).inDays == 1) return 'Kemarin';
  return '${dua(waktu.day)}/${dua(waktu.month)}';
}

/// Aturan murni fitur chat (tanpa Flutter, tanpa jaringan).
class AturanChat {
  AturanChat._();

  static final RegExp _regexTag = RegExp(r'(?:^|\s)@([^\s@]*)$');

  /// Teks pratinjau pesan terakhir pada daftar percakapan.
  static String pratinjau(PercakapanChat p) {
    if (p.pesanTerakhir == null) {
      return p.grup ? '${p.jumlahAnggota} anggota' : 'Mulai obrolan';
    }
    final awalan = p.pesanTerakhirMilikSaya
        ? 'Anda: '
        : (p.grup && p.pengirimTerakhir != null
              ? '${p.pengirimTerakhir}: '
              : '');
    return '$awalan${p.pesanTerakhir}';
  }

  /// Galat validasi form grup (null = valid). Pemilihan teman mengalahkan nama.
  static String? galatFormGrup({
    required bool modeTambah,
    required String nama,
    required int jumlahDipilih,
  }) {
    String? galat;
    if (!modeTambah && nama.trim().isEmpty) {
      galat = 'Isi nama grup terlebih dahulu.';
    }
    if (jumlahDipilih == 0) galat = 'Pilih minimal satu teman.';
    return galat;
  }

  /// Label & status tombol pada hasil pencarian profil.
  static ({String label, bool aktif}) tombolPermintaan(String? status) {
    switch (status) {
      case 'diri_sendiri':
        return (label: 'INI ID ANDA', aktif: false);
      case 'teman':
        return (label: 'SUDAH BERTEMAN', aktif: false);
      case 'menunggu_konfirmasi':
        return (label: 'MENUNGGU KONFIRMASI', aktif: false);
      case 'meminta_pertemanan':
        return (label: 'TERIMA PERMINTAAN', aktif: true);
      default:
        return (label: 'TAMBAH TEMAN', aktif: true);
    }
  }

  /// true bila aksi pada profil ini adalah menerima permintaan yang masuk.
  static bool menerimaPermintaan(ProfilChat p) =>
      p.status == 'meminta_pertemanan' && p.permintaanId != null;

  /// ID pesan terbesar yang sudah tersimpan di server (abaikan pesan sementara).
  static int idTerakhir(List<PesanChat> pesan) => pesan
      .where((p) => !p.sedangDikirim)
      .fold(0, (m, p) => p.id > m ? p.id : m);

  /// Pesan dari [masuk] yang belum ada di [ada].
  static List<PesanChat> pesanBaru(
    List<PesanChat> ada,
    List<PesanChat> masuk,
  ) => masuk.where((b) => !ada.any((p) => p.id == b.id)).toList();

  /// 0 = mengirim, 1 = terkirim, 2 = sampai, 3 = dibaca.
  static int statusKirim(PesanChat p, StatusChat s) {
    if (p.sedangDikirim) return 0;
    if (p.id <= s.dibacaSemuaId) return 3;
    if (p.id <= s.diterimaSemuaId) return 2;
    return 1;
  }

  static String? teksMengetik(StatusChat s, {required bool grup}) {
    final nama = s.mengetik.map((e) => e.nama).toList();
    if (nama.isEmpty) return null;
    return grup ? '${nama.join(', ')} sedang mengetik…' : 'sedang mengetik…';
  }

  /// Apakah status baru berbeda sehingga layar perlu diperbarui.
  static bool statusBerubah(
    List<PesanChat> pesan,
    StatusChat lama,
    StatusChat baru,
  ) {
    final adaHapusBaru = pesan.any(
      (p) => !p.dihapus && baru.dihapusIds.contains(p.id),
    );
    return adaHapusBaru ||
        baru.diterimaSemuaId != lama.diterimaSemuaId ||
        baru.dibacaSemuaId != lama.dibacaSemuaId ||
        baru.mengetik.map((e) => e.id).join(',') !=
            lama.mengetik.map((e) => e.id).join(',');
  }

  /// Kueri setelah '@' di posisi kursor (null bila tidak sedang menandai).
  static String? kueriTag(String teks, int kursor, {required bool grup}) {
    if (!grup) return null;
    if (kursor < 0 || kursor > teks.length) return null;
    return _regexTag.firstMatch(teks.substring(0, kursor))?.group(1);
  }

  static List<ProfilChat> kandidatTag(
    PercakapanChat percakapan,
    String? kueri,
    int? sayaId,
  ) {
    final q = kueri;
    if (q == null || !percakapan.grup) return const [];
    return percakapan.anggota
        .where(
          (a) =>
              a.id != sayaId && a.nama.toLowerCase().contains(q.toLowerCase()),
        )
        .take(6)
        .toList();
  }

  /// Teks baru + posisi kursor setelah memilih tag; null bila tak ada '@'.
  static ({String teks, int kursor})? sisipTag(
    String teks,
    int kursorAsli,
    String nama,
  ) {
    final kursor = kursorAsli.clamp(0, teks.length);
    final i = teks.substring(0, kursor).lastIndexOf('@');
    if (i < 0) return null;
    return (
      teks: '${teks.substring(0, i)}@$nama ${teks.substring(kursor)}',
      kursor: i + nama.length + 2,
    );
  }

  /// Tag yang masih tertulis di [isi].
  static Map<int, String> tagTerpakai(String isi, Map<int, String> dipilih) => {
    for (final e in dipilih.entries)
      if (isi.contains('@${e.value}')) e.key: e.value,
  };

  static bool bolehHapus(PesanChat p, PercakapanChat percakapan) =>
      !p.sistem &&
      !p.dihapus &&
      !p.sedangDikirim &&
      (p.milikSaya || (percakapan.grup && percakapan.sayaAdmin));

  static bool hariSama(DateTime? a, DateTime? b) =>
      a != null &&
      b != null &&
      a.year == b.year &&
      a.month == b.month &&
      a.day == b.day;

  static List<Produk> saringProduk(List<Produk> daftar, String kataKunci) =>
      kataKunci.trim().isEmpty
      ? daftar
      : daftar
            .where(
              (p) => p.nama.toLowerCase().contains(kataKunci.toLowerCase()),
            )
            .toList();

  // ---- pesan sementara (ditampilkan selama pengiriman) ----

  static int _idSementara() => -DateTime.now().microsecondsSinceEpoch;

  static PesanChat sementaraTeks({
    required int percakapanId,
    required String isi,
    PesanChat? balas,
    Map<int, String> tag = const {},
  }) => PesanChat(
    id: _idSementara(),
    percakapanId: percakapanId,
    jenis: 'teks',
    isi: isi,
    milikSaya: true,
    dibuatPada: DateTime.now(),
    sedangDikirim: true,
    balasId: balas?.id,
    balasan: balas == null
        ? null
        : BalasanChat(
            id: balas.id,
            jenis: balas.jenis,
            isi: balas.isi,
            dihapus: balas.dihapus,
            pengirimNama: balas.pengirim?.nama,
            milikSaya: balas.milikSaya,
          ),
    tag: [for (final e in tag.entries) TagChat(id: e.key, nama: e.value)],
  );

  static PesanChat sementaraFoto(int percakapanId) => PesanChat(
    id: _idSementara(),
    percakapanId: percakapanId,
    jenis: 'gambar',
    isi: 'Mengirim foto...',
    milikSaya: true,
    dibuatPada: DateTime.now(),
    sedangDikirim: true,
  );

  static PesanChat sementaraDokumen(int percakapanId, String nama, int ukuran) =>
      PesanChat(
        id: _idSementara(),
        percakapanId: percakapanId,
        jenis: 'dokumen',
        isi: nama,
        namaLampiran: nama,
        ukuranLampiran: ukuran,
        milikSaya: true,
        dibuatPada: DateTime.now(),
        sedangDikirim: true,
      );

  static String teksBagikanProduk(Produk p) => 'Membagikan produk: ${p.nama}';

  static PesanChat sementaraProduk(int percakapanId, Produk p) => PesanChat(
    id: _idSementara(),
    percakapanId: percakapanId,
    jenis: 'produk',
    isi: teksBagikanProduk(p),
    produkId: p.id,
    produk: ProdukChat(
      id: p.id,
      nama: p.nama,
      harga: p.harga,
      kategori: p.kategori,
      merek: p.merek,
      gambarUrl: p.fotoUrl,
    ),
    milikSaya: true,
    dibuatPada: DateTime.now(),
    sedangDikirim: true,
  );
}
