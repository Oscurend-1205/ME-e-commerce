import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/rincian_pesanan/domain/aturan_rincian_pesanan.dart';
import 'package:fashion_store/fitur/rincian_pesanan/domain/rincian_pesanan_repository.dart';
import 'package:fashion_store/fitur/rincian_pesanan/domain/usecases/alihkan_pesanan_ke_cod.dart';
import 'package:fashion_store/fitur/rincian_pesanan/domain/usecases/muat_rincian_pesanan.dart';
import 'package:fashion_store/fitur/rincian_pesanan/domain/usecases/sinkronkan_pembayaran.dart';
import 'package:fashion_store/fitur/rincian_pesanan/domain/usecases/ubah_status_pesanan.dart';
import 'package:fashion_store/fitur/rincian_pesanan/presentation/pilihan_alasan_cod.dart';
import 'package:fashion_store/fitur/rincian_pesanan/presentation/rincian_pesanan_controller.dart';
import 'package:fashion_store/models/pesanan.dart';
import 'package:flutter_test/flutter_test.dart';

Pesanan _pesanan(
  String status, {
  int total = 110000,
  String? resi,
  int indeks = 0,
  String? snapToken,
}) => Pesanan(
  id: 7,
  nomorPesanan: 'ME-7',
  status: status,
  subtotal: 100000,
  ongkir: 10000,
  total: total,
  namaPenerima: 'Ani',
  alamat: 'Jl. Contoh',
  nomorResi: resi,
  indeksPemberhentian: indeks,
  snapToken: snapToken,
);

class _Repo implements RincianPesananRepository {
  Hasil<Pesanan> hasil = Sukses(_pesanan('diproses'));
  List<Hasil<Pesanan>> antrean = [];
  String? statusTerbaru;
  Hasil<void> hasilUbah = const Sukses<void>(null);
  Hasil<Map<String, dynamic>?> hasilCod = const Sukses({'id': 7});
  int panggilan = 0;
  String? statusDikirim;
  String? alasanDikirim;

  @override
  Future<Hasil<Pesanan>> rincian(int id) async {
    panggilan++;
    if (antrean.isNotEmpty) {
      return antrean.length > 1 ? antrean.removeAt(0) : antrean.first;
    }
    return hasil;
  }

  @override
  Future<String?> statusPesananTerbaru(String nomorPesanan) async =>
      statusTerbaru;

  @override
  Future<Hasil<void>> ubahStatus(int id, String status) async {
    statusDikirim = status;
    return hasilUbah;
  }

  @override
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(
    int id, {
    required String alasan,
  }) async {
    alasanDikirim = alasan;
    return hasilCod;
  }
}

RincianPesananController _buat(_Repo repo, {bool login = true}) =>
    RincianPesananController(
      pesananId: 7,
      muat: MuatRincianPesanan(repo),
      sinkron: SinkronkanPembayaran(repo),
      ubahStatus: UbahStatusPesanan(repo),
      alihkanKeCod: AlihkanPesananKeCod(repo),
      sudahLogin: () => login,
    );

void main() {
  group('AturanRincianPesanan', () {
    test('batas COD 2.500.000', () {
      expect(AturanRincianPesanan.codMelebihiBatas(2500000), isFalse);
      expect(AturanRincianPesanan.codMelebihiBatas(2500001), isTrue);
    });

    test('alasanAkhir: teks bebas hanya dipakai untuk "lainnya"', () {
      const lain = AturanRincianPesanan.alasanLain;
      expect(
        AturanRincianPesanan.alasanAkhir(lain, 'Ganti rencana'),
        'Ganti rencana',
      );
      expect(AturanRincianPesanan.alasanAkhir(lain, ''), lain);
      expect(
        AturanRincianPesanan.alasanAkhir(
          'Lebih nyaman membayar saat barang tiba',
          'abaikan',
        ),
        'Lebih nyaman membayar saat barang tiba',
      );
      expect(
        AturanRincianPesanan.alasanAkhir(null, ''),
        AturanRincianPesanan.alasanBawaan,
      );
    });

    test('adaPerubahan: status, resi, atau titik pemberhentian', () {
      final a = _pesanan('dikirim', resi: 'R1', indeks: 1);
      expect(AturanRincianPesanan.adaPerubahan(null, a), isTrue);
      expect(
        AturanRincianPesanan.adaPerubahan(
          a,
          _pesanan('dikirim', resi: 'R1', indeks: 1),
        ),
        isFalse,
      );
      expect(
        AturanRincianPesanan.adaPerubahan(
          a,
          _pesanan('selesai', resi: 'R1', indeks: 1),
        ),
        isTrue,
      );
      expect(
        AturanRincianPesanan.adaPerubahan(
          a,
          _pesanan('dikirim', resi: 'R2', indeks: 1),
        ),
        isTrue,
      );
      expect(
        AturanRincianPesanan.adaPerubahan(
          a,
          _pesanan('dikirim', resi: 'R1', indeks: 2),
        ),
        isTrue,
      );
    });
  });

  group('PilihanAlasanCod', () {
    test('memilih alasan, "lainnya" memunculkan teks bebas', () {
      final p = PilihanAlasanCod();
      var n = 0;
      p.addListener(() => n++);

      expect(p.terpilih, isNull);
      p.pilih(AturanRincianPesanan.daftarAlasanCod.first);
      expect(p.alasanLain, isFalse);

      p.pilih(AturanRincianPesanan.alasanLain);
      p.teks.text = 'Tulis sendiri';
      expect(p.alasanLain, isTrue);
      expect(p.alasanAkhir, 'Tulis sendiri');
      expect(n, 2);
      p.dispose();
    });
  });

  group('RincianPesananController', () {
    test('belum login → kosong tanpa memanggil API', () async {
      final repo = _Repo();
      final c = _buat(repo, login: false);
      await c.mulai();
      expect(c.keadaan, KeadaanMuat.kosong);
      expect(repo.panggilan, 0);
    });

    test('muat berhasil', () async {
      final c = _buat(_Repo());
      await c.mulai();
      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.pesanan!.status, 'diproses');
    });

    test('404 → kosong; galat lain → galat dengan pesan', () async {
      final repo = _Repo()..hasil = const Gagal('Tidak ada', kode: '404');
      final c = _buat(repo);
      await c.mulai();
      expect(c.keadaan, KeadaanMuat.kosong);

      repo.hasil = const Gagal('Server error', kode: '500');
      await c.muat();
      expect(c.keadaan, KeadaanMuat.galat);
      expect(c.pesanGalat, 'Server error');
    });

    test('menunggu bayar yang sudah berubah di server → muat ulang', () async {
      final repo = _Repo()
        ..antrean = [
          Sukses(_pesanan('menunggu_pembayaran', snapToken: 't')),
          Sukses(_pesanan('dibayar')),
        ]
        ..statusTerbaru = 'dibayar';
      final c = _buat(repo);
      await c.mulai();
      expect(repo.panggilan, 2);
      expect(c.pesanan!.status, 'dibayar');
    });

    test('menunggu bayar tanpa token tidak disinkronkan', () async {
      final repo = _Repo()
        ..hasil = Sukses(_pesanan('menunggu_pembayaran'))
        ..statusTerbaru = 'dibayar';
      final c = _buat(repo);
      await c.mulai();
      expect(repo.panggilan, 1);
    });

    test('muatSenyap: hanya memperbarui bila ada perubahan', () async {
      final repo = _Repo()..hasil = Sukses(_pesanan('dikirim', resi: 'R1'));
      final c = _buat(repo);
      await c.mulai();

      var n = 0;
      c.addListener(() => n++);
      await c.muatSenyap();
      expect(n, 0);

      repo.hasil = Sukses(_pesanan('selesai', resi: 'R1'));
      await c.muatSenyap();
      expect(n, 1);
      expect(c.pesanan!.status, 'selesai');
    });

    test('muatSenyap tidak mengganti keadaan saat gagal', () async {
      final repo = _Repo();
      final c = _buat(repo);
      await c.mulai();
      repo.hasil = const Gagal('offline');
      await c.muatSenyap();
      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.pesanan, isNotNull);
    });

    test('ubahStatus sukses → muat ulang; gagal → tidak', () async {
      final repo = _Repo()..hasil = Sukses(_pesanan('dikirim'));
      final c = _buat(repo);
      await c.mulai();

      repo.hasil = Sukses(_pesanan('selesai'));
      final ok = await c.ubahStatus('selesai');
      expect(ok, isA<Sukses<void>>());
      expect(repo.statusDikirim, 'selesai');
      expect(c.pesanan!.status, 'selesai');
      expect(c.sedangMemperbaruiStatus, isFalse);

      final sebelum = repo.panggilan;
      repo.hasilUbah = const Gagal('ditolak');
      final gagal = await c.ubahStatus('dibatalkan');
      expect(gagal, isA<Gagal<void>>());
      expect(repo.panggilan, sebelum);
      expect(c.sedangMemperbaruiStatus, isFalse);
    });

    test('muatSenyap ditunda saat sedang memperbarui status', () async {
      final repo = _Repo()..hasil = Sukses(_pesanan('dikirim'));
      final c = _buat(repo);
      await c.mulai();

      c.sedangMemperbaruiStatus = true;
      repo.hasil = Sukses(_pesanan('selesai'));
      await c.muatSenyap();
      expect(c.pesanan!.status, 'dikirim');
    });

    test('alihkanKeCod mengirim alasan, bawaan bila kosong', () async {
      final repo = _Repo();
      final c = _buat(repo);
      await c.mulai();

      await c.alihkanKeCod('Saldo tidak cukup');
      expect(repo.alasanDikirim, 'Saldo tidak cukup');

      await c.alihkanKeCod('');
      expect(repo.alasanDikirim, AturanRincianPesanan.alasanBawaan);

      repo.hasilCod = const Gagal('ditolak');
      expect(await c.alihkanKeCod('x'), isA<Gagal<Map<String, dynamic>?>>());
      expect(c.sedangMemperbaruiStatus, isFalse);
    });

    test('logout mengosongkan pesanan', () async {
      var login = true;
      final repo = _Repo();
      final c = RincianPesananController(
        pesananId: 7,
        muat: MuatRincianPesanan(repo),
        sinkron: SinkronkanPembayaran(repo),
        ubahStatus: UbahStatusPesanan(repo),
        alihkanKeCod: AlihkanPesananKeCod(repo),
        sudahLogin: () => login,
      );
      await c.mulai();
      login = false;
      await c.saatAuthBerubah();
      expect(c.pesanan, isNull);
      expect(c.keadaan, KeadaanMuat.kosong);
    });

    test('dispose saat memuat tidak melempar', () async {
      final c = _buat(_Repo());
      final f = c.mulai();
      c.dispose();
      await f;
    });
  });
}
