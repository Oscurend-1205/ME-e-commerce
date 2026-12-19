import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/alamat/domain/alamat_repository.dart';
import 'package:fashion_store/fitur/alamat/domain/aturan_alamat.dart';
import 'package:fashion_store/fitur/alamat/domain/lokasi_repository.dart';
import 'package:fashion_store/fitur/alamat/domain/usecases/cari_destinasi.dart';
import 'package:fashion_store/fitur/alamat/domain/usecases/kelola_alamat.dart';
import 'package:fashion_store/fitur/alamat/domain/usecases/simpan_alamat.dart';
import 'package:fashion_store/fitur/alamat/domain/usecases/tentukan_wilayah_titik.dart';
import 'package:fashion_store/fitur/alamat/presentation/buku_alamat_controller.dart';
import 'package:fashion_store/fitur/alamat/presentation/form_alamat_controller.dart';
import 'package:fashion_store/fitur/alamat/presentation/pemilih_destinasi_controller.dart';
import 'package:fashion_store/models/alamat.dart';
import 'package:fashion_store/models/lokasi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

Alamat _a(
  String id, {
  String label = 'Rumah',
  bool utama = false,
  int? serverId,
  String? kotaId = '17596',
  String alamat = 'Jl. Contoh 1',
}) => Alamat(
  id: id,
  serverId: serverId ?? int.tryParse(id),
  nama: 'Ani',
  telepon: '+62 812',
  alamat: alamat,
  label: label,
  utama: utama,
  kotaId: kotaId,
  kotaNama: kotaId == null ? null : 'Sleman',
  kodePos: kotaId == null ? null : '55511',
);

class _RepoAlamat implements AlamatRepository {
  final ValueNotifier<List<Alamat>> _daftar;
  final ValueNotifier<bool> _memuat = ValueNotifier(false);
  Hasil<Alamat>? hasilSimpan;
  Hasil<void> hasilAksi = const Sukses<void>(null);
  Alamat? disimpan;
  int muatDipanggil = 0;

  _RepoAlamat([List<Alamat> awal = const []]) : _daftar = ValueNotifier(awal);

  @override
  ValueListenable<List<Alamat>> get daftar => _daftar;
  @override
  ValueListenable<bool> get sedangMemuat => _memuat;

  @override
  Future<void> muat() async => muatDipanggil++;

  @override
  Future<Hasil<Alamat>> simpan(Alamat alamat) async {
    disimpan = alamat;
    return hasilSimpan ?? Sukses(alamat);
  }

  @override
  Future<Hasil<void>> jadikanUtama(Alamat alamat) async => hasilAksi;

  @override
  Future<Hasil<void>> hapus(Alamat alamat) async => hasilAksi;
}

class _Lokasi implements LokasiRepository {
  HasilLokasiGps gps = const HasilLokasiGps(
    berhasil: true,
    latitude: -7.7,
    longitude: 110.4,
  );
  HasilReverseGeocode? geo = const HasilReverseGeocode(
    alamatJalan: 'Jl. Kaliurang',
    kota: 'Sleman',
    provinsi: 'DIY',
    kodePos: '55511',
    labelKotaLengkap: 'Sleman, DIY',
  );
  HasilCocokanRajaOngkir? cocok = const HasilCocokanRajaOngkir(
    destinasi: DestinasiRajaOngkir(
      id: '17596',
      label: 'Depok, Sleman',
      namaKota: 'Sleman',
      kecamatan: 'Depok',
      provinsi: 'DIY',
      kodePos: '55281',
    ),
  );
  ({double lat, double lng})? koor = (lat: -7.75, lng: 110.38);
  Hasil<List<DestinasiRajaOngkir>> hasilCari = const Sukses([]);
  final kueriCari = <String>[];

  @override
  Future<HasilLokasiGps> lokasiSaatIni() async => gps;

  @override
  Future<HasilReverseGeocode?> reverseGeocode(double lat, double lng) async =>
      geo;

  @override
  Future<HasilCocokanRajaOngkir?> cocokanDestinasi({
    String? kodePos,
    String? kelurahan,
    String? kecamatan,
    String? kota,
    String? provinsi,
  }) async => cocok;

  @override
  Future<({double lat, double lng})?> geocodeAlamat(String kueri) async => koor;

  @override
  Future<Hasil<List<DestinasiRajaOngkir>>> cariDestinasi(
    String kataKunci,
  ) async {
    kueriCari.add(kataKunci);
    return hasilCari;
  }
}

FormAlamatController _form(
  _RepoAlamat repo,
  _Lokasi lokasi, {
  Alamat? awal,
  bool login = true,
  bool opsiSimpan = false,
  int jumlah = 0,
}) => FormAlamatController(
  simpan: SimpanAlamat(repo),
  wilayah: TentukanWilayahTitik(lokasi),
  lokasi: lokasi,
  jumlahAlamatAda: jumlah,
  sudahLogin: login,
  alamatAwal: awal,
  tampilkanOpsiSimpan: opsiSimpan,
  namaProfil: ' Budi ',
  teleponProfil: '+62 8123',
);

void main() {
  group('AturanAlamat', () {
    test('saring per filter', () {
      final d = [
        _a('1', utama: true),
        _a('2', label: 'Kantor'),
        _a('3', label: 'Lainnya'),
      ];
      expect(AturanAlamat.saring(d, 'Semua'), hasLength(3));
      expect(AturanAlamat.saring(d, 'Utama').single.id, '1');
      expect(AturanAlamat.saring(d, 'Kantor').single.id, '2');
      expect(AturanAlamat.saring(d, 'Apartemen'), isEmpty);
    });

    test('alamat utama tidak boleh dihapus bila ada alamat lain', () {
      final utama = _a('1', utama: true);
      expect(AturanAlamat.penghalangHapus(utama, 2), isNotNull);
      expect(AturanAlamat.penghalangHapus(utama, 1), isNull);
      expect(AturanAlamat.penghalangHapus(_a('2'), 5), isNull);
    });

    test('nomor telepon: kode negara dibuang lalu ditambahkan lagi', () {
      expect(AturanAlamat.tanpaKodeNegara('+62 812 345'), '812 345');
      expect(AturanAlamat.tanpaKodeNegara('62812'), '812');
      expect(AturanAlamat.tanpaKodeNegara('0812'), '812');
      expect(AturanAlamat.teleponLengkap('0812'), '+62 812');
    });

    test('alamat lengkap tidak menggandakan teks kota', () {
      expect(
        AturanAlamat.alamatLengkap('Jl. A 1', 'Sleman - 55511'),
        'Jl. A 1, Sleman - 55511',
      );
      expect(
        AturanAlamat.alamatLengkap('Jl. A 1, Sleman - 55511', 'Sleman - 55511'),
        'Jl. A 1, Sleman - 55511',
      );
      expect(AturanAlamat.alamatLengkap(' Jl. A 1 ', ''), 'Jl. A 1');
    });

    test('bawaan alamat pertama: Rumah + utama', () {
      expect(AturanAlamat.labelBawaan(0), 'Rumah');
      expect(AturanAlamat.utamaBawaan(0), isTrue);
      expect(AturanAlamat.labelBawaan(2), 'Lainnya');
      expect(AturanAlamat.utamaBawaan(2), isFalse);
    });
  });

  group('SimpanAlamat', () {
    test('kota wajib', () async {
      final repo = _RepoAlamat();
      final hasil = await SimpanAlamat(repo)(
        _a('1', kotaId: null),
        simpanKeAkun: true,
      );
      expect((hasil as Gagal<Alamat>).kode, SimpanAlamat.kodeKotaWajib);
      expect(repo.disimpan, isNull);
    });

    test('alamat sekali pakai tidak menyentuh repositori', () async {
      final repo = _RepoAlamat();
      final a = _a('x');
      final hasil = await SimpanAlamat(repo)(a, simpanKeAkun: false);
      expect((hasil as Sukses<Alamat>).data, same(a));
      expect(repo.disimpan, isNull);
    });

    test(
      'simpan ke akun meneruskan ke repositori; galat diberi pesan bawaan',
      () async {
        final repo = _RepoAlamat();
        await SimpanAlamat(repo)(_a('1'), simpanKeAkun: true);
        expect(repo.disimpan?.id, '1');

        repo.hasilSimpan = const Gagal('');
        final gagal = await SimpanAlamat(repo)(_a('1'), simpanKeAkun: true);
        expect((gagal as Gagal<Alamat>).pesan, 'Gagal menyimpan alamat.');
      },
    );
  });

  group('TentukanWilayahTitik', () {
    test(
      'cocok → WilayahCocok, tak cocok → WilayahTerdeteksi, tanpa geo → TakDikenal',
      () async {
        final l = _Lokasi();
        expect(await TentukanWilayahTitik(l)(1, 2), isA<WilayahCocok>());

        l.cocok = null;
        expect(await TentukanWilayahTitik(l)(1, 2), isA<WilayahTerdeteksi>());

        l.geo = null;
        expect(await TentukanWilayahTitik(l)(1, 2), isA<WilayahTakDikenal>());
      },
    );
  });

  group('BukuAlamatController', () {
    BukuAlamatController buat(_RepoAlamat r) => BukuAlamatController(
      repo: r,
      utama: JadikanAlamatUtama(r),
      hapus: HapusAlamat(r),
    );

    test('filter dan penerusan perubahan daftar dari repositori', () {
      final repo = _RepoAlamat([
        _a('1', utama: true),
        _a('2', label: 'Kantor'),
      ]);
      final c = buat(repo);
      var n = 0;
      c.addListener(() => n++);

      c.pilihFilter('Kantor');
      expect(c.terfilter.single.id, '2');
      expect(n, 1);

      repo._daftar.value = [_a('2', label: 'Kantor')];
      expect(n, 2);
      expect(c.daftar, hasLength(1));
      c.dispose();
    });

    test('penghalang hapus memakai jumlah alamat saat ini', () {
      final repo = _RepoAlamat([_a('1', utama: true), _a('2')]);
      final c = buat(repo);
      expect(c.penghalangHapus(repo.daftar.value.first), isNotNull);
      expect(c.penghalangHapus(repo.daftar.value.last), isNull);
      c.dispose();
    });

    test('jadikan utama / hapus meneruskan hasil repositori', () async {
      final repo = _RepoAlamat([_a('1')]);
      final c = buat(repo);
      expect(await c.jadikanUtama(_a('1')), isA<Sukses<void>>());
      repo.hasilAksi = const Gagal('ditolak');
      expect(await c.hapus(_a('1')), isA<Gagal<void>>());
      c.dispose();
    });
  });

  group('FormAlamatController', () {
    test('alamat baru: penerima dari profil, alamat pertama utama', () {
      final c = _form(_RepoAlamat(), _Lokasi());
      expect(c.nama.text, 'Budi');
      expect(c.telepon.text, '8123');
      expect(c.label, 'Rumah');
      expect(c.jadikanUtama, isTrue);
      c.dispose();
    });

    test('alamat baru berikutnya: Lainnya, bukan utama', () {
      final c = _form(_RepoAlamat(), _Lokasi(), jumlah: 2);
      expect(c.label, 'Lainnya');
      expect(c.jadikanUtama, isFalse);
      c.dispose();
    });

    test('mengubah alamat lama mengisi form dari alamat itu', () {
      final awal = Alamat(
        id: '9',
        serverId: 9,
        nama: 'Siti',
        telepon: '+62 8999',
        alamat: 'Jl. Lama 2',
        label: 'Kantor',
        catatan: 'pagar biru',
        utama: true,
        kotaId: '1',
        kotaNama: 'Sleman',
        kodePos: '55511',
        latitude: -7.7,
        longitude: 110.4,
      );
      final c = _form(_RepoAlamat(), _Lokasi(), awal: awal, jumlah: 3);
      expect(c.nama.text, 'Siti');
      expect(c.telepon.text, '8999');
      expect(c.kota.text, 'Sleman - 55511');
      expect(c.label, 'Kantor');
      expect(c.latitude, -7.7);
      c.dispose();
    });

    test('GPS berhasil: geser peta, isi wilayah RajaOngkir', () async {
      final c = _form(_RepoAlamat(), _Lokasi());
      double? lat;
      c.pindahkanPeta = (a, b) => lat = a;

      final galat = await c.gunakanLokasiSaatIni();

      expect(galat, isNull);
      expect(lat, -7.7);
      expect(c.kotaId, '17596');
      expect(c.kota.text, 'Depok, Sleman');
      expect(c.alamat.text, 'Jl. Kaliurang');
      expect(c.statusPeta, contains('cocok dengan RajaOngkir'));
      expect(c.kecamatanTeks.text, 'Depok');
      expect(c.kabupatenTeks.text, 'Sleman');
      expect(c.provinsiTeks.text, 'DIY');
      expect(c.idRajaOngkirTeks.text, '17596');
      expect(c.sedangMemuatGps, isFalse);
      expect(c.sedangReverseGeocode, isFalse);
      c.dispose();
    });

    test('GPS gagal: mengembalikan pesan dan status', () async {
      final l = _Lokasi()
        ..gps = const HasilLokasiGps(
          berhasil: false,
          pesanGalat: 'Izin ditolak',
        );
      final c = _form(_RepoAlamat(), l);
      expect(await c.gunakanLokasiSaatIni(), 'Izin ditolak');
      expect(c.statusPeta, 'Izin ditolak');
      expect(c.sedangMemuatGps, isFalse);
      c.dispose();
    });

    test(
      'titik tanpa kecocokan RajaOngkir: simpan nama kota, minta pilih manual',
      () async {
        final l = _Lokasi()..cocok = null;
        final c = _form(_RepoAlamat(), l);
        await c.prosesKoordinat(-7.7, 110.4);
        expect(c.kotaId, isNull);
        expect(c.kotaNama, 'Sleman');
        expect(c.kota.text, 'Sleman, DIY');
        expect(c.statusPeta, contains('manual'));
        c.dispose();
      },
    );

    test('titik tanpa geocode: hanya koordinat', () async {
      final l = _Lokasi()..geo = null;
      final c = _form(_RepoAlamat(), l);
      await c.prosesKoordinat(-7.7, 110.4);
      expect(c.statusPeta, contains('-7.70000'));
      c.dispose();
    });

    test('pilih destinasi manual menggeser pin ke wilayahnya', () async {
      final l = _Lokasi();
      final c = _form(_RepoAlamat(), l);
      double? lng;
      c.pindahkanPeta = (a, b) => lng = b;

      await c.pilihDestinasi(l.cocok!.destinasi);

      expect(c.kotaId, '17596');
      expect(c.longitude, 110.38);
      expect(lng, 110.38);
      c.dispose();
    });

    test(
      'simpan: kota belum dipilih → Gagal, tidak memanggil repositori',
      () async {
        final repo = _RepoAlamat();
        final c = _form(repo, _Lokasi());
        c.alamat.text = 'Jl. A';
        final hasil = await c.simpan();
        expect(hasil, isA<Gagal<Alamat>>());
        expect(repo.disimpan, isNull);
        expect(c.sedangMenyimpan, isFalse);
        c.dispose();
      },
    );

    test('simpan ke akun membangun alamat lengkap dan meneruskannya', () async {
      final repo = _RepoAlamat();
      final l = _Lokasi();
      final c = _form(repo, l);
      await c.prosesKoordinat(-7.7, 110.4);
      c.nama.text = ' Budi ';
      c.telepon.text = '0812';
      c.alamat.text = 'Jl. Kaliurang 5';

      final hasil = await c.simpan();

      expect(hasil, isA<Sukses<Alamat>>());
      final a = repo.disimpan!;
      expect(a.nama, 'Budi');
      expect(a.telepon, '+62 812');
      expect(a.alamat, 'Jl. Kaliurang 5, Depok, Sleman');
      expect(a.kotaId, '17596');
      c.dispose();
    });

    test(
      'dari checkout tanpa "simpan ke buku alamat": alamat sekali pakai',
      () async {
        final repo = _RepoAlamat();
        final c = _form(repo, _Lokasi(), opsiSimpan: true);
        await c.prosesKoordinat(-7.7, 110.4);
        c.ubahSimpanKeBuku(false);

        final hasil = await c.simpan();

        expect(hasil, isA<Sukses<Alamat>>());
        expect(repo.disimpan, isNull);
        c.dispose();
      },
    );

    test('belum login: alamat sekali pakai', () async {
      final repo = _RepoAlamat();
      final c = _form(repo, _Lokasi(), login: false);
      await c.prosesKoordinat(-7.7, 110.4);
      await c.simpan();
      expect(repo.disimpan, isNull);
      c.dispose();
    });
  });

  group('PemilihDestinasiController', () {
    test('kata awal bawaan "Jakarta"; mulai mencari', () async {
      final l = _Lokasi();
      final c = PemilihDestinasiController(cari: CariDestinasi(l));
      expect(c.kata.text, 'Jakarta');
      await c.mulai();
      expect(l.kueriCari, ['Jakarta']);
      c.dispose();
    });

    test('kata < 2 huruf tidak dicari', () async {
      final l = _Lokasi();
      final c = PemilihDestinasiController(cari: CariDestinasi(l));
      await c.cari(' a ');
      expect(l.kueriCari, isEmpty);
      expect(c.memuat, isFalse);
      c.dispose();
    });

    test('hasil dan galat', () async {
      final l = _Lokasi()
        ..hasilCari = const Sukses([
          DestinasiRajaOngkir(id: '1', label: 'A', namaKota: 'A'),
        ]);
      final c = PemilihDestinasiController(cari: CariDestinasi(l));
      await c.cari('Sle');
      expect(c.hasil, hasLength(1));
      expect(c.memuat, isFalse);

      l.hasilCari = const Gagal('Gagal memuat destinasi RajaOngkir.');
      await c.cari('Sle');
      expect(c.galat, 'Gagal memuat destinasi RajaOngkir.');
      c.dispose();
    });

    test('debounce: hanya ketikan terakhir yang dicari', () async {
      final l = _Lokasi();
      final c = PemilihDestinasiController(
        cari: CariDestinasi(l),
        debounce: const Duration(milliseconds: 30),
      );
      c.saatKetik('sl');
      c.saatKetik('sle');
      c.saatKetik('slem');
      await Future<void>.delayed(const Duration(milliseconds: 120));
      expect(l.kueriCari, ['slem']);
      c.dispose();
    });
  });
}
