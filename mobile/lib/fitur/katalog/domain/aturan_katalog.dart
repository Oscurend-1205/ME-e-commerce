import '../../../models/produk.dart';

/// Satu "story" (lingkaran kategori) di katalog. [kategori] null = semua.
class StoryKatalog {
  final String label;
  final String? kategori;
  const StoryKatalog(this.label, this.kategori);
}

/// Posisi awal/transisi pilihan story + kategori.
class PilihanStory {
  final String story;
  final String? kategori;
  const PilihanStory(this.story, this.kategori);
}

/// Aturan murni katalog: story, filter sub-kategori, urutan, penyaringan,
/// dan turunan tampilan kartu (tanpa Flutter).
class AturanKatalog {
  const AturanKatalog._();

  // Master stories ME Atelier (Beranda).
  static const List<StoryKatalog> storiesBeranda = [
    StoryKatalog('Baru Tiba', null),
    StoryKatalog('Wanita', null),
    StoryKatalog('Pria', null),
    StoryKatalog('Aksesori', 'Aksesori'),
    StoryKatalog('Lookbook', null),
    StoryKatalog('Sale', null),
  ];

  // Story di Jelajah: kategori fungsional.
  static const List<StoryKatalog> storiesJelajah = [
    StoryKatalog('Atasan & Kemeja', 'Atasan'),
    StoryKatalog('Bawahan & Celana', 'Bawahan'),
    StoryKatalog('Outerwear & Jas', 'Outerwear'),
    StoryKatalog('Kulit & Tas', 'Aksesori'),
  ];

  static const StoryKatalog storyLookbook = StoryKatalog('Lookbook', null);

  static List<StoryKatalog> stories({required bool modeJelajah}) =>
      modeJelajah ? storiesJelajah : storiesBeranda;

  static const List<String> chipsPria = [
    'SEMUA',
    'SUITING & BLAZER',
    'KEMEJA & SHIRTING',
    'KNITWEAR',
    'CELANA TAILORED',
  ];

  static const String urutanBawaan = 'KURASI TERBARU';
  static const List<String> opsiUrutan = [
    'KURASI TERBARU',
    'HARGA: RENDAH KE TINGGI',
    'HARGA: TINGGI KE RENDAH',
    'TERPOPULER',
  ];

  /// Story awal & kategori saat layar dibuka.
  static PilihanStory pilihanAwal({
    required bool modeJelajah,
    String? storyAwal,
  }) {
    if (!modeJelajah) return const PilihanStory('Baru Tiba', null);
    if (storyAwal == 'Semua') return const PilihanStory('Semua', null);
    final awal = storyAwal ?? 'Atasan & Kemeja';
    for (final s in storiesJelajah) {
      if (s.label == awal) return PilihanStory(awal, s.kategori);
    }
    // Story di luar daftar Jelajah (mis. Lookbook): semua produk.
    return const PilihanStory('Semua', null);
  }

  /// Hasil memilih kategori; [storySaatIni] dipertahankan bila kategori tak
  /// dikenali.
  static PilihanStory pilihKategori(
    String? kategori, {
    required bool modeJelajah,
    required String storySaatIni,
  }) {
    final kat = (kategori == null || kategori == 'Semua') ? null : kategori;
    var story = storySaatIni;
    if (kat == null) {
      story = modeJelajah ? 'Atasan & Kemeja' : 'Baru Tiba';
    } else if (kat == 'Atasan' || kat == 'Bawahan' || kat == 'Pakaian') {
      story = modeJelajah ? 'Atasan & Kemeja' : 'Wanita';
    } else if (kat == 'Aksesori') {
      story = 'Aksesori';
    }
    return PilihanStory(story, kat);
  }

  /// Cari story berdasarkan label (tanpa peduli huruf besar/kecil), pertama di
  /// daftar mode aktif lalu di master Beranda. Null bila tidak dikenal.
  static StoryKatalog? cariStory(String label, {required bool modeJelajah}) {
    bool cocok(StoryKatalog s) => s.label.toLowerCase() == label.toLowerCase();
    return stories(modeJelajah: modeJelajah).where(cocok).firstOrNull ??
        storiesBeranda.where(cocok).firstOrNull;
  }

  static const _storyFungsional = {
    'Atasan & Kemeja',
    'Bawahan & Celana',
    'Outerwear & Jas',
    'Kulit & Tas',
  };

  /// Kategori yang dikirim ke server: hanya untuk story fungsional Jelajah.
  static String? kategoriServer(String story, String? kategoriTerpilih) =>
      _storyFungsional.contains(story) ? kategoriTerpilih : null;

  /// Story "Sale": harga <= 150000 atau stok < 30. Lainnya: salinan apa adanya.
  static List<Produk> saringStory(String story, List<Produk> daftar) =>
      story == 'Sale'
      ? daftar.where((p) => p.harga <= 150000 || p.stok < 30).toList()
      : List.of(daftar);

  /// Produk paling baru (ID terbesar), dibatasi [batas] untuk Beranda.
  static List<Produk> produkBaruTiba(List<Produk> daftar, {int batas = 4}) {
    final hasil = List<Produk>.from(daftar);
    hasil.sort((a, b) => b.id.compareTo(a.id));
    if (hasil.length > batas) return hasil.sublist(0, batas);
    return hasil;
  }

  static const Map<String, List<String>> _kataWanita = {
    'OUTERWEAR & COAT': ['coat', 'mantel', 'outer', 'jaket', 'blazer'],
    'SUITING & TAILORED': ['suit', 'setelan', 'blazer', 'tailor', 'celana'],
    'SILK & DRESSES': ['gaun', 'dress', 'sutra', 'silk', 'rok'],
    'KNITWEAR KASMIR': ['rajut', 'knit', 'kasmir', 'sweater', 'syal'],
  };

  static const Map<String, List<String>> _kataPria = {
    'SUITING & BLAZER': ['blazer', 'jas', 'suit', 'setelan'],
    'KEMEJA & SHIRTING': ['kemeja', 'shirt', 'poplin', 'atasan'],
    'MANTEL': ['mantel', 'coat', 'outer', 'jaket'],
    'KNITWEAR': ['rajut', 'knit', 'sweater', 'kasmir'],
    'CELANA TAILORED': ['celana', 'trouser', 'pant', 'pleat'],
  };

  static List<Produk> _saringKata(List<Produk> daftar, List<String> kata) {
    final f = daftar.where((p) {
      final s = '${p.nama} ${p.deskripsi ?? ''} ${p.kategori}'.toLowerCase();
      return kata.any(s.contains);
    }).toList();
    // Bila tak ada yang cocok, tampilkan semuanya.
    return f.isNotEmpty ? f : daftar;
  }

  /// Filter sub-kategori (Wanita/Pria) lalu urutan.
  static List<Produk> filterDanUrut(
    List<Produk> daftar, {
    required String story,
    required String subKategoriWanita,
    required String subKategoriPria,
    required String urutan,
  }) {
    var hasil = List<Produk>.from(daftar);

    if (story == 'Wanita') {
      final kata = _kataWanita[subKategoriWanita];
      if (kata != null) {
        hasil = _saringKata(hasil, kata);
      } else if (subKategoriWanita == 'AKSESORI') {
        final f = hasil.where((p) => p.kategori.toLowerCase() == 'aksesori');
        if (f.isNotEmpty) hasil = f.toList();
      }
    } else if (story == 'Pria') {
      final kata = _kataPria[subKategoriPria];
      if (kata != null) hasil = _saringKata(hasil, kata);
    }

    if (urutan == 'HARGA: RENDAH KE TINGGI') {
      hasil.sort((a, b) => a.harga.compareTo(b.harga));
    } else if (urutan == 'HARGA: TINGGI KE RENDAH') {
      hasil.sort((a, b) => b.harga.compareTo(a.harga));
    } else if (urutan == 'TERPOPULER') {
      hasil.sort((a, b) => b.stok.compareTo(a.stok));
    }
    return hasil;
  }

  /// Nama warna dekoratif kartu editorial (deterministik dari ID produk).
  static String namaWarna(Produk produk, {required bool isPria}) => isPria
      ? (produk.id % 2 == 0 ? 'Noir / Arang' : 'Deep Charcoal')
      : (produk.id % 2 == 0 ? 'Obsidian' : 'Blanc Ivoire');

  /// Angka "Terjual N" dekoratif (deterministik dari ID produk).
  static int jumlahTerjual(Produk produk) => (produk.id * 7 + 3) % 50 + 1;
}
