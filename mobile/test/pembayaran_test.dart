import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/pembayaran/domain/aturan_midtrans.dart';
import 'package:fashion_store/fitur/pembayaran/domain/aturan_pembayaran_berhasil.dart';
import 'package:fashion_store/fitur/pembayaran/domain/aturan_qris.dart';
import 'package:fashion_store/fitur/pembayaran/domain/pembayaran_repository.dart';
import 'package:fashion_store/fitur/pembayaran/domain/usecases/alihkan_pembayaran_ke_cod.dart';
import 'package:fashion_store/fitur/pembayaran/domain/usecases/batalkan_pesanan_bayar.dart';
import 'package:fashion_store/fitur/pembayaran/domain/usecases/cek_status_pembayaran.dart';
import 'package:fashion_store/fitur/pembayaran/domain/usecases/muat_pesanan_berhasil.dart';
import 'package:fashion_store/fitur/pembayaran/domain/usecases/muat_pesanan_cod.dart';
import 'package:fashion_store/fitur/pembayaran/domain/usecases/muat_pesanan_pembayaran.dart';
import 'package:fashion_store/fitur/pembayaran/domain/usecases/simulasi_bayar.dart';
import 'package:fashion_store/fitur/pembayaran/presentation/konfirmasi_cod_controller.dart';
import 'package:fashion_store/fitur/pembayaran/presentation/pembayaran_berhasil_controller.dart';
import 'package:fashion_store/fitur/pembayaran/presentation/pembayaran_midtrans_controller.dart';
import 'package:fashion_store/fitur/pembayaran/presentation/pembayaran_qris_controller.dart';
import 'package:fashion_store/fitur/pembayaran/presentation/pesan_aksi.dart';
import 'package:fashion_store/models/pesanan.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json({
  String status = 'menunggu_pembayaran',
  int total = 365000,
  String? snapToken,
  String? redirectUrl,
}) => {
  'id': 99,
  'nomor_pesanan': 'ORD-1',
  'status': status,
  'subtotal': 350000,
  'ongkir': 15000,
  'total': total,
  'nama_penerima': 'Auril',
  'alamat': 'Jl. Kaliurang, Sleman, Yogyakarta',
  'nama_kurir': 'JNE',
  'metode_pembayaran': 'QRIS',
  'is_cod': false,
  'snap_token': snapToken,
  'redirect_url': redirectUrl,
};

Pesanan _pesanan({String status = 'menunggu_pembayaran', int total = 365000}) =>
    Pesanan.fromJson(_json(status: status, total: total));

class _RepoPalsu implements PembayaranRepository {
  /// Antrean hasil rincian; elemen terakhir dipakai berulang.
  List<Hasil<Pesanan>> rincian = [Sukses(_pesanan())];
  int panggilanRincian = 0;

  /// Antrean status; elemen terakhir dipakai berulang. Null = tanpa data.
  List<String?> status = [null];
  int panggilanStatus = 0;
  Object? galatStatus;

  Hasil<void> hasilUbah = const Sukses<void>(null);
  final ubah = <String>[];

  Hasil<Map<String, dynamic>?> hasilCod = const Sukses(null);
  final alasanCod = <String>[];

  @override
  Future<Hasil<Pesanan>> rincianPesanan(int id) async {
    final i = panggilanRincian < rincian.length
        ? panggilanRincian
        : rincian.length - 1;
    panggilanRincian++;
    return rincian[i];
  }

  @override
  Future<String?> statusPesananTerbaru(String nomorPesanan) async {
    if (galatStatus != null) throw galatStatus!;
    final i = panggilanStatus < status.length
        ? panggilanStatus
        : status.length - 1;
    panggilanStatus++;
    return status[i];
  }

  @override
  Future<Hasil<void>> ubahStatus(int id, String s) async {
    ubah.add('$id:$s');
    return hasilUbah;
  }

  @override
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(
    int id, {
    required String alasan,
  }) async {
    alasanCod.add(alasan);
    return hasilCod;
  }
}

PembayaranMidtransController _midtrans(
  _RepoPalsu repo, {
  String snapToken = 'tok',
  String? redirectUrl,
  int? total,
  List<PesanAksi>? pesan,
  void Function()? selesai,
  void Function(Map<String, dynamic>?)? cod,
  void Function()? batal,
  void Function()? dimuat,
}) {
  return PembayaranMidtransController(
    pesananId: 99,
    snapToken: snapToken,
    nomorPesanan: 'ORD-1',
    redirectUrl: redirectUrl,
    total: total,
    muat: MuatPesananPembayaran(repo),
    cekStatus: CekStatusPembayaran(repo),
    simulasi: SimulasiBayar(repo),
    batalkan: BatalkanPesananBayar(repo),
    alihkan: AlihkanPembayaranKeCod(repo),
    basisRedirect: () => 'https://snap.test/v4/redirection',
    saatSelesaiBayar: selesai ?? () {},
    saatPesan: (p) => pesan?.add(p),
    saatKonfirmasiCod: cod ?? (_) {},
    saatDibatalkan: batal ?? () {},
    saatPesananDimuat: dimuat ?? () {},
  );
}

void main() {
  group('AturanMidtrans', () {
    test('status selesai bayar (tidak peka huruf besar)', () {
      for (final s in [
        'menunggu_konfirmasi',
        'dibayar',
        'DIPROSES',
        'dikirim',
        'selesai',
      ]) {
        expect(AturanMidtrans.statusSelesaiBayar(s), isTrue, reason: s);
      }
      expect(AturanMidtrans.statusSelesaiBayar('menunggu_pembayaran'), isFalse);
      expect(AturanMidtrans.statusSelesaiBayar('dibatalkan'), isFalse);
      expect(AturanMidtrans.statusSelesaiBayar(''), isFalse);
    });

    test('URL redirect: settlement/capture/order_id', () {
      expect(
        AturanMidtrans.urlPembayaranSelesai(
          'https://x?transaction_status=settlement',
          'ORD-1',
        ),
        isTrue,
      );
      expect(
        AturanMidtrans.urlPembayaranSelesai(
          'https://x?transaction_status=capture',
          'ORD-1',
        ),
        isTrue,
      );
      expect(
        AturanMidtrans.urlPembayaranSelesai(
          'https://x?order_id=ord-1&y=1',
          'ORD-1',
        ),
        isTrue,
      );
      expect(
        AturanMidtrans.urlPembayaranSelesai(
          'https://app.midtrans.com/snap/v4/redirection/abc',
          'ORD-1',
        ),
        isFalse,
      );
    });

    test('urutan prioritas URL pembayaran', () {
      String url({String? r, String? rp, String t = '', String? tp}) =>
          AturanMidtrans.urlPembayaran(
            redirectUrl: r,
            redirectUrlPesanan: rp,
            snapToken: t,
            snapTokenPesanan: tp,
            basisRedirect: 'https://b',
          );
      expect(url(r: 'https://r', rp: 'https://rp', t: 'tok'), 'https://r');
      expect(url(r: '', rp: 'https://rp', t: 'tok'), 'https://rp');
      expect(url(t: 'tok', tp: 'tp'), 'https://b/tok');
      expect(url(tp: 'tp'), 'https://b/tp');
      expect(url(), '');
    });

    test('batas COD dan alasan akhir', () {
      expect(AturanMidtrans.codDiizinkan(2500000), isTrue);
      expect(AturanMidtrans.codDiizinkan(2500001), isFalse);
      expect(
        AturanMidtrans.alasanAkhir(
          AturanMidtrans.alasanCod.last,
          'Tulis sendiri',
        ),
        'Tulis sendiri',
      );
      expect(
        AturanMidtrans.alasanAkhir(AturanMidtrans.alasanCod.last, ''),
        AturanMidtrans.alasanCod.last,
      );
      expect(
        AturanMidtrans.alasanAkhir(AturanMidtrans.alasanCod.first, 'abaikan'),
        AturanMidtrans.alasanCod.first,
      );
      expect(AturanMidtrans.intervalPolling, const Duration(seconds: 4));
    });
  });

  group('AturanQris', () {
    test('pembayaran diterima', () {
      for (final s in ['dibayar', 'diproses', 'dikirim', 'selesai']) {
        expect(AturanQris.pembayaranDiterima(s), isTrue);
      }
      expect(AturanQris.pembayaranDiterima('menunggu_pembayaran'), isFalse);
      expect(AturanQris.pembayaranDiterima('menunggu_konfirmasi'), isFalse);
    });

    test('detik sisa awal', () {
      final sekarang = DateTime(2026, 1, 1, 10);
      expect(AturanQris.detikSisaAwal(null, sekarang), 900);
      expect(AturanQris.detikSisaAwal('', sekarang), 900);
      expect(AturanQris.detikSisaAwal('bukan-tanggal', sekarang), 900);
      expect(AturanQris.detikSisaAwal('2026-01-01T09:00:00', sekarang), 900);
      expect(AturanQris.detikSisaAwal('2026-01-01T10:02:00', sekarang), 120);
    });

    test('format waktu', () {
      expect(AturanQris.formatWaktu(900), '15:00');
      expect(AturanQris.formatWaktu(65), '01:05');
      expect(AturanQris.formatWaktu(0), '00:00');
    });

    test('QR efektif dan resmi Midtrans', () {
      expect(
        AturanQris.stringQrEfektif(
          qrString: 'QRSTR',
          nomorPesanan: 'A',
          total: 1,
        ),
        'QRSTR',
      );
      final bawaan = AturanQris.stringQrEfektif(
        qrString: '',
        nomorPesanan: 'ORD-1',
        total: 365000,
      );
      expect(bawaan, contains('ORD-1'));
      expect(bawaan, contains('06365000')); // panjang 6 + nominal
      expect(
        AturanQris.urlQrEfektif(
          qrUrl: 'https://m.midtrans.com/q',
          stringQr: 'x',
        ),
        'https://m.midtrans.com/q',
      );
      expect(
        AturanQris.urlQrEfektif(qrUrl: null, stringQr: 'a b'),
        'https://api.qrserver.com/v1/create-qr-code/?size=400x400&margin=15&data=a%20b',
      );
      expect(
        AturanQris.qrResmiMidtrans('https://api.sandbox.midtrans.com/qr'),
        isTrue,
      );
      expect(AturanQris.qrResmiMidtrans('https://lain.com/qr'), isFalse);
      expect(AturanQris.qrResmiMidtrans(null), isFalse);
    });
  });

  group('AturanPembayaranBerhasil', () {
    test('nama depan', () {
      expect(AturanPembayaranBerhasil.namaDepan(''), 'Klien');
      expect(AturanPembayaranBerhasil.namaDepan('  '), 'Klien');
      expect(AturanPembayaranBerhasil.namaDepan('Tamu'), 'Klien');
      expect(AturanPembayaranBerhasil.namaDepan('Auril Aditya'), 'Auril');
    });

    test('label status', () {
      expect(AturanPembayaranBerhasil.labelStatus('DIBAYAR'), 'LUNAS');
      expect(AturanPembayaranBerhasil.labelStatus('selesai'), 'LUNAS');
      expect(AturanPembayaranBerhasil.labelStatus('dibatalkan'), 'DIBATALKAN');
      expect(
        AturanPembayaranBerhasil.labelStatus('menunggu_konfirmasi'),
        'TERKONFIRMASI',
      );
      expect(AturanPembayaranBerhasil.labelStatus(null), 'TERKONFIRMASI');
    });

    test('estimasi kedatangan cadangan', () {
      expect(
        AturanPembayaranBerhasil.estimasiKedatangan(null),
        '± 3 hari kerja',
      );
      expect(
        AturanPembayaranBerhasil.estimasiKedatangan('xx'),
        '± 3 hari kerja',
      );
    });

    test('koordinat tujuan', () {
      expect(
        AturanPembayaranBerhasil.koordinatTujuan('Jl. A, Surabaya').lat,
        -7.2575,
      );
      expect(
        AturanPembayaranBerhasil.koordinatTujuan('Sleman, JOGJA').lng,
        110.3695,
      );
      expect(
        AturanPembayaranBerhasil.koordinatTujuan('Kota tak dikenal').lat,
        -6.2088,
      );
      expect(AturanPembayaranBerhasil.koordinatTujuan(null).lng, 106.8456);
    });
  });

  group('use case', () {
    test(
      'MuatPesananBerhasil mengecek ulang ke Midtrans saat menunggu',
      () async {
        final repo = _RepoPalsu()
          ..rincian = [Sukses(_pesanan()), Sukses(_pesanan(status: 'dibayar'))]
          ..status = ['dibayar'];
        final hasil = await MuatPesananBerhasil(repo)(99);
        expect(repo.panggilanStatus, 1);
        expect(repo.panggilanRincian, 2);
        expect((hasil as Sukses<Pesanan>).data.status, 'dibayar');
      },
    );

    test('MuatPesananBerhasil tidak mengecek bila sudah lunas', () async {
      final repo = _RepoPalsu()
        ..rincian = [Sukses(_pesanan(status: 'dibayar'))];
      await MuatPesananBerhasil(repo)(99);
      expect(repo.panggilanStatus, 0);
      expect(repo.panggilanRincian, 1);
    });

    test('MuatPesananBerhasil tetap sukses bila cek ulang melempar', () async {
      final repo = _RepoPalsu()..galatStatus = StateError('x');
      final hasil = await MuatPesananBerhasil(repo)(99);
      expect(hasil, isA<Sukses<Pesanan>>());
    });

    test('MuatPesananBerhasil meneruskan galat', () async {
      final repo = _RepoPalsu()..rincian = [const Gagal('mati', kode: '500')];
      final hasil = await MuatPesananBerhasil(repo)(99);
      expect(hasil, isA<Gagal<Pesanan>>());
    });

    test('MuatPesananCod: data awal dipakai saat server gagal', () async {
      final repo = _RepoPalsu()..rincian = [const Gagal('mati', kode: '500')];
      final hasil = await MuatPesananCod(repo)(99, _json());
      expect((hasil as Sukses<Pesanan>).data.nomorPesanan, 'ORD-1');
      final tanpa = await MuatPesananCod(repo)(99, null);
      expect(tanpa, isA<Gagal<Pesanan>>());
    });

    test('SimulasiBayar dan Batalkan memakai status yang benar', () async {
      final repo = _RepoPalsu();
      await SimulasiBayar(repo)(99);
      await BatalkanPesananBayar(repo)(99);
      expect(repo.ubah, ['99:dibayar', '99:dibatalkan']);
    });

    test('AlihkanPembayaranKeCod: alasan bawaan bila null', () async {
      final repo = _RepoPalsu();
      await AlihkanPembayaranKeCod(repo)(99, null);
      await AlihkanPembayaranKeCod(repo)(99, 'Alasan saya');
      expect(repo.alasanCod, [AturanMidtrans.alasanCodBawaan, 'Alasan saya']);
    });
  });

  group('PembayaranMidtransController', () {
    test('URL & total: argumen halaman dulu, lalu pesanan', () async {
      final repo = _RepoPalsu()
        ..rincian = [
          Sukses(
            Pesanan.fromJson(
              _json(redirectUrl: 'https://dari-pesanan', total: 777),
            ),
          ),
        ];
      var dimuat = 0;
      final c = _midtrans(repo, snapToken: '', dimuat: () => dimuat++);
      expect(c.urlPembayaran, '');
      expect(c.nominalTotal, 0);
      await c.muatPesanan();
      expect(c.urlPembayaran, 'https://dari-pesanan');
      expect(c.nominalTotal, 777);
      expect(dimuat, 1);
      c.dispose();

      final c2 = _midtrans(repo, redirectUrl: 'https://arg', total: 5);
      expect(c2.urlPembayaran, 'https://arg');
      expect(c2.nominalTotal, 5);
      c2.dispose();
    });

    test('cek manual: belum lunas, tanpa data, galat, lunas', () async {
      final repo = _RepoPalsu()..status = ['menunggu_pembayaran'];
      final pesan = <PesanAksi>[];
      var selesai = 0;
      final c = _midtrans(repo, pesan: pesan, selesai: () => selesai++);

      await c.periksaStatusManual();
      expect(
        pesan.last.pesan,
        'Status: MENUNGGU_PEMBAYARAN — belum ada konfirmasi pembayaran.',
      );
      expect(pesan.last.jenis, JenisPesanAksi.menunggu);
      expect(c.sedangMemeriksa, isFalse);

      repo.status = [null];
      repo.panggilanStatus = 0;
      await c.periksaStatusManual();
      expect(
        pesan.last.pesan,
        'Belum ada notifikasi pembayaran dari Midtrans.',
      );

      repo.galatStatus = StateError('x');
      await c.periksaStatusManual();
      expect(pesan.last.jenis, JenisPesanAksi.galat);
      expect(pesan.last.pesan, startsWith('Gagal mengecek status: '));

      repo.galatStatus = null;
      repo.status = ['dibayar'];
      repo.panggilanStatus = 0;
      final sebelum = pesan.length;
      await c.periksaStatusManual();
      expect(selesai, 1);
      expect(pesan.length, sebelum);
      expect(c.sedangMemeriksa, isFalse);
      c.dispose();
    });

    testWidgets('polling tiap 4 detik berhenti setelah lunas', (tester) async {
      final repo = _RepoPalsu()
        ..status = ['menunggu_pembayaran', 'menunggu_pembayaran', 'dibayar'];
      var selesai = 0;
      final c = _midtrans(repo, selesai: () => selesai++);
      c.mulaiPolling();

      await tester.pump(const Duration(seconds: 3));
      expect(repo.panggilanStatus, 0);
      await tester.pump(const Duration(seconds: 1));
      expect(repo.panggilanStatus, 1);
      await tester.pump(const Duration(seconds: 4));
      expect(repo.panggilanStatus, 2);
      await tester.pump(const Duration(seconds: 4));
      expect(selesai, 1);
      final dipanggil = repo.panggilanStatus;
      await tester.pump(const Duration(seconds: 12));
      expect(repo.panggilanStatus, dipanggil);
      c.dispose();
    });

    testWidgets('dispose membatalkan polling', (tester) async {
      final repo = _RepoPalsu();
      final c = _midtrans(repo)..mulaiPolling();
      c.dispose();
      await tester.pump(const Duration(seconds: 20));
      expect(repo.panggilanStatus, 0);
    });

    test(
      'simulasi dev: toast sukses lalu selesai; tetap selesai walau gagal',
      () async {
        final urutan = <String>[];
        final repo = _RepoPalsu();
        final c = _midtrans(
          repo,
          pesan: null,
          selesai: () => urutan.add('selesai'),
        );
        await c.simulasiBayarDev();
        expect(repo.ubah, ['99:dibayar']);
        expect(urutan, ['selesai']);

        repo.hasilUbah = const Gagal<void>('ditolak');
        await c.simulasiBayarDev();
        expect(urutan, ['selesai', 'selesai']);
        c.dispose();
      },
    );

    test(
      'alihkan ke COD: sukses membawa data, gagal menampilkan pesan',
      () async {
        final repo = _RepoPalsu()..hasilCod = const Sukses({'id': 99});
        Map<String, dynamic>? diterima;
        final pesan = <PesanAksi>[];
        final c = _midtrans(repo, pesan: pesan, cod: (d) => diterima = d);
        await c.alihkanKeCod('Alasan');
        expect(repo.alasanCod, ['Alasan']);
        expect(diterima, {'id': 99});
        expect(c.sedangMemprosesAksi, isFalse);

        repo.hasilCod = const Gagal('ditolak server');
        await c.alihkanKeCod('Alasan 2');
        expect(pesan.last.pesan, 'ditolak server');
        expect(pesan.last.jenis, JenisPesanAksi.galat);
        c.dispose();
      },
    );

    test('batalkan pesanan', () async {
      final repo = _RepoPalsu();
      final pesan = <PesanAksi>[];
      var batal = 0;
      final c = _midtrans(repo, pesan: pesan, batal: () => batal++);
      await c.batalkanPesanan();
      expect(repo.ubah, ['99:dibatalkan']);
      expect(pesan.single.pesan, 'Pesanan ORD-1 berhasil dibatalkan.');
      expect(batal, 1);

      repo.hasilUbah = const Gagal<void>('gagal batal');
      await c.batalkanPesanan();
      expect(pesan.last.pesan, 'gagal batal');
      expect(batal, 1);
      c.dispose();
    });
  });

  group('PembayaranQrisController', () {
    PembayaranQrisController buat(
      _RepoPalsu repo, {
      String? expiredAt,
      required void Function() diterima,
    }) => PembayaranQrisController(
      pesananId: 99,
      nomorPesanan: 'ORD-1',
      expiredAt: expiredAt,
      cekStatus: CekStatusPembayaran(repo),
      simulasi: SimulasiBayar(repo),
      saatPembayaranDiterima: diterima,
      sekarang: () => DateTime(2026, 1, 1, 10),
    );

    testWidgets('hitung mundur dan polling awal + tiap 4 detik', (
      tester,
    ) async {
      final repo = _RepoPalsu()..status = ['menunggu_pembayaran'];
      final c = buat(repo, expiredAt: '2026-01-01T10:00:10', diterima: () {});
      expect(c.detikSisa, 10);
      c.mulai();
      expect(repo.panggilanStatus, 1); // cek langsung saat mulai
      await tester.pump(const Duration(seconds: 1));
      expect(c.detikSisa, 9);
      expect(c.waktuSisa, '00:09');
      await tester.pump(const Duration(seconds: 3));
      expect(repo.panggilanStatus, 2);
      c.dispose();
    });

    testWidgets('berhenti dan memberi tahu saat dibayar', (tester) async {
      final repo = _RepoPalsu()..status = ['menunggu_pembayaran', 'dibayar'];
      var diterima = 0;
      final c = buat(repo, diterima: () => diterima++);
      c.mulai();
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(diterima, 1);
      expect(c.pembayaranDiterima, isTrue);
      final dipanggil = repo.panggilanStatus;
      await tester.pump(const Duration(seconds: 20));
      expect(repo.panggilanStatus, dipanggil);
      expect(c.detikSisa, lessThanOrEqualTo(900 - 4));
      c.dispose();
    });

    test('saya sudah bayar: dialog hanya bila belum diterima', () async {
      final repo = _RepoPalsu()..status = ['menunggu_pembayaran'];
      var diterima = 0;
      final c = buat(repo, diterima: () => diterima++);
      expect(await c.sayaSudahBayar(), isTrue);
      expect(c.sedangMemproses, isFalse);

      repo.status = ['dibayar'];
      repo.panggilanStatus = 0;
      expect(await c.sayaSudahBayar(), isFalse);
      expect(diterima, 1);
      c.dispose();
    });

    test('simulasi bayar mengubah status lalu mengecek', () async {
      final repo = _RepoPalsu()..status = ['menunggu_pembayaran'];
      final c = buat(repo, diterima: () {});
      await c.simulasiBayar();
      expect(repo.ubah, ['99:dibayar']);
      expect(repo.panggilanStatus, 1);
      c.dispose();
    });
  });

  group('PembayaranBerhasilController', () {
    test('mulai memuat dan menyegarkan keranjang/katalog', () async {
      final repo = _RepoPalsu()
        ..rincian = [Sukses(_pesanan(status: 'dibayar'))];
      var segar = 0;
      final c = PembayaranBerhasilController(
        pesananId: 99,
        muat: MuatPesananBerhasil(repo),
        namaPengguna: () => 'Auril Aditya',
        segarkanKeranjangDanKatalog: () => segar++,
      );
      expect(c.keadaan, KeadaanMuat.memuat);
      await c.mulai();
      expect(segar, 1);
      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.namaDepan, 'Auril');
      expect(c.labelStatus, 'LUNAS');
      c.dispose();
    });

    test('galat memuat menyimpan pesan', () async {
      final repo = _RepoPalsu()..rincian = [const Gagal('offline')];
      final c = PembayaranBerhasilController(
        pesananId: 99,
        muat: MuatPesananBerhasil(repo),
        namaPengguna: () => 'Tamu',
        segarkanKeranjangDanKatalog: () {},
      );
      await c.mulai();
      expect(c.keadaan, KeadaanMuat.galat);
      expect(c.pesanGalat, 'offline');
      expect(c.namaDepan, 'Klien');
      c.dispose();
    });
  });

  group('KonfirmasiCodController', () {
    KonfirmasiCodController buat(
      _RepoPalsu repo, {
      Map<String, dynamic>? awal,
    }) => KonfirmasiCodController(
      pesananId: 99,
      dataPesananAwal: awal,
      muat: MuatPesananCod(repo),
    );

    test('berhasil dari server', () async {
      final c = buat(_RepoPalsu());
      await c.muat();
      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.pesanan?.nomorPesanan, 'ORD-1');
      c.dispose();
    });

    test('gagal tetapi ada data awal', () async {
      final repo = _RepoPalsu()..rincian = [const Gagal('mati')];
      final c = buat(repo, awal: _json());
      await c.muat();
      expect(c.keadaan, KeadaanMuat.berhasil);
      c.dispose();
    });

    test('404 menjadi kosong, galat lain menyimpan pesan', () async {
      final repo = _RepoPalsu()
        ..rincian = [const Gagal('tidak ada', kode: '404')];
      final c = buat(repo);
      await c.muat();
      expect(c.keadaan, KeadaanMuat.kosong);

      repo.rincian = [const Gagal('server error', kode: '500')];
      repo.panggilanRincian = 0;
      await c.muat();
      expect(c.keadaan, KeadaanMuat.galat);
      expect(c.pesanGalat, 'server error');
      c.dispose();
    });
  });
}
