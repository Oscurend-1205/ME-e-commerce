import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/checkout/domain/aturan_pembayaran.dart';
import 'package:fashion_store/fitur/checkout/domain/checkout_repository.dart';
import 'package:fashion_store/fitur/checkout/domain/lanjutan_pembayaran.dart';
import 'package:fashion_store/fitur/checkout/domain/pesanan_dibuat.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/alihkan_ke_cod.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/bayar_sekarang.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/cek_kesehatan_midtrans.dart';
import 'package:fashion_store/fitur/checkout/presentation/checkout_pembayaran_controller.dart';
import 'package:fashion_store/fitur/me_pay/domain/aturan_me_pay.dart';
import 'package:fashion_store/fitur/me_pay/domain/dompet_me_pay.dart';
import 'package:fashion_store/fitur/me_pay/domain/me_pay_repository.dart';
import 'package:fashion_store/fitur/me_pay/domain/sinyal_me_pay.dart';
import 'package:fashion_store/fitur/me_pay/domain/transaksi_me_pay.dart';
import 'package:fashion_store/fitur/me_pay/domain/usecases/buat_topup.dart';
import 'package:fashion_store/fitur/me_pay/domain/usecases/cek_topup.dart';
import 'package:fashion_store/fitur/me_pay/domain/usecases/muat_dompet.dart';
import 'package:fashion_store/fitur/me_pay/domain/usecases/muat_riwayat.dart';
import 'package:fashion_store/fitur/me_pay/presentation/bayar_topup_controller.dart';
import 'package:fashion_store/fitur/me_pay/presentation/kartu_me_pay_ringkas.dart';
import 'package:fashion_store/fitur/me_pay/presentation/me_pay_controller.dart';
import 'package:fashion_store/fitur/me_pay/presentation/topup_me_pay_controller.dart';
import 'package:fashion_store/models/alamat.dart';
import 'package:fashion_store/models/metode_pembayaran.dart';
import 'package:fashion_store/services/state_pengguna.dart';
import 'package:fashion_store/widgets/format_rupiah.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TransaksiMePay _trx({
  int id = 1,
  String referensi = 'TOPUP-1',
  String jenis = 'topup',
  String arah = 'masuk',
  String status = 'menunggu',
  int nominal = 50000,
  String? metode = 'qris',
  DateTime? kedaluwarsa,
  int? saldoSesudah,
}) => TransaksiMePay(
  id: id,
  referensi: referensi,
  jenis: jenis,
  arah: arah,
  status: status,
  nominal: nominal,
  metode: metode,
  kedaluwarsaPada: kedaluwarsa,
  saldoSesudah: saldoSesudah,
  qrUrl: 'https://midtrans.test/qr.png',
);

DompetMePay _dompet({int saldo = 100000}) => DompetMePay(
  saldo: saldo,
  bankVa: const [
    OpsiBankVa(kode: 'bca', nama: 'BCA'),
    OpsiBankVa(kode: 'bni', nama: 'BNI'),
  ],
);

class _RepoMePay implements MePayRepository {
  Hasil<DompetMePay> hasilDompet = Sukses(_dompet());
  Hasil<RiwayatMePay> Function(int halaman) hasilRiwayat = (h) => Sukses(
    RiwayatMePay(transaksi: [_trx(id: h)], halaman: h, totalHalaman: 2),
  );
  Hasil<TransaksiMePay> hasilBuat = Sukses(_trx());
  final List<Hasil<TransaksiMePay>> antrianCek = [];
  int panggilanBuat = 0;
  int panggilanCek = 0;
  int panggilanDompet = 0;

  @override
  Future<Hasil<DompetMePay>> dompet() async {
    panggilanDompet++;
    return hasilDompet;
  }

  @override
  Future<Hasil<RiwayatMePay>> riwayat({int halaman = 1}) async =>
      hasilRiwayat(halaman);

  @override
  Future<Hasil<TransaksiMePay>> buatTopUp({
    required int nominal,
    required String metode,
    String? bank,
  }) async {
    panggilanBuat++;
    return hasilBuat;
  }

  @override
  Future<Hasil<TransaksiMePay>> cekTopUp(String referensi) async {
    panggilanCek++;
    return antrianCek.isEmpty
        ? Sukses(_trx(referensi: referensi))
        : antrianCek.removeAt(0);
  }
}

class _RepoCheckout extends Fake implements CheckoutRepository {
  @override
  Future<Hasil<Map<String, dynamic>?>> statusMidtrans() async =>
      const Sukses(null);
}

MetodePembayaran _metode(int id, String kode) =>
    MetodePembayaran(id: id, kode: kode, nama: 'Metode $kode');

void main() {
  group('AturanMePay', () {
    test('parseNominal mengabaikan karakter non-angka', () {
      expect(AturanMePay.parseNominal('Rp 50.000'), 50000);
      expect(AturanMePay.parseNominal(''), isNull);
      expect(AturanMePay.parseNominal('abc'), isNull);
    });

    test('validasiNominal: batas bawah, atas, dan batas saldo', () {
      final d = _dompet(saldo: 9990000);
      expect(AturanMePay.validasiNominal(null, d), isNotNull);
      expect(AturanMePay.validasiNominal(5000, d), contains('Minimal'));
      expect(AturanMePay.validasiNominal(3000000, d), contains('Maksimal'));
      // 9.990.000 + 50.000 melewati batas saldo 10.000.000.
      expect(AturanMePay.validasiNominal(50000, d), contains('Saldo ME Pay'));
      expect(AturanMePay.validasiNominal(10000, d), isNull);
    });

    test('formatWaktu dan label', () {
      expect(AturanMePay.formatWaktu(125), '02:05');
      expect(AturanMePay.formatWaktu(3725), '01:02:05');
      expect(AturanMePay.formatWaktu(-4), '00:00');
      expect(AturanMePay.labelMetode('va_bca'), 'Virtual Account BCA');
      expect(AturanMePay.labelMetode('qris'), 'QRIS');
      expect(
        AturanMePay.formatTanggal(DateTime(2026, 12, 19, 14, 5)),
        '19 Des 2026, 14:05',
      );
    });

    test('nominalBertanda memberi tanda sesuai arah', () {
      expect(AturanMePay.nominalBertanda(_trx()), '+${formatRupiah(50000)}');
      expect(
        AturanMePay.nominalBertanda(_trx(arah: 'keluar', nominal: 1000)),
        '-${formatRupiah(1000)}',
      );
    });
  });

  group('model', () {
    test('DompetMePay.fromJson dan kekurangan', () {
      final d = DompetMePay.fromJson({
        'saldo': 25000,
        'min_topup': 10000,
        'maks_topup': 2000000,
        'maks_saldo': 10000000,
        'bank_va': [
          {'kode': 'bca', 'nama': 'BCA'},
        ],
        'transaksi_terakhir': [
          {'id': 3, 'referensi': 'R', 'jenis': 'topup', 'arah': 'masuk'},
        ],
      });
      expect(d.saldo, 25000);
      expect(d.bankVa.single.kode, 'bca');
      expect(d.transaksiTerakhir, hasLength(1));
      expect(d.kekuranganUntuk(100000), 75000);
      expect(d.kekuranganUntuk(20000), 0);
      expect(d.cukupUntuk(25000), isTrue);
    });

    test('TransaksiMePay.fromJson memetakan QR, VA, dan waktu', () {
      final t = TransaksiMePay.fromJson({
        'id': '7',
        'referensi': 'TOPUP-X',
        'jenis': 'topup',
        'arah': 'masuk',
        'status': 'menunggu',
        'nominal': '50000',
        'metode': 'va_bca',
        'va_number': '8123',
        'bank': 'BCA',
        'kedaluwarsa_pada': '2026-12-19T10:00:00+07:00',
      });
      expect(t.id, 7);
      expect(t.nominal, 50000);
      expect(t.pakaiVa, isTrue);
      expect(t.pakaiQris, isFalse);
      expect(t.vaNumber, '8123');
      expect(t.kedaluwarsaPada, isNotNull);
      expect(t.menunggu, isTrue);
    });
  });

  group('BuatTopUp', () {
    test('nominal tidak valid ditolak tanpa memanggil server', () async {
      final repo = _RepoMePay();
      final hasil = await BuatTopUp(
        repo,
      )(dompet: _dompet(), nominal: 500, metode: 'qris');
      expect(hasil, isA<Gagal<TransaksiMePay>>());
      expect(repo.panggilanBuat, 0);
    });

    test('virtual account tanpa bank ditolak', () async {
      final repo = _RepoMePay();
      final hasil = await BuatTopUp(
        repo,
      )(dompet: _dompet(), nominal: 50000, metode: 'va');
      expect((hasil as Gagal).pesan, contains('bank'));
      expect(repo.panggilanBuat, 0);
    });

    test('nominal valid diteruskan ke server', () async {
      final repo = _RepoMePay();
      final hasil = await BuatTopUp(
        repo,
      )(dompet: _dompet(), nominal: 50000, metode: 'qris');
      expect(hasil, isA<Sukses<TransaksiMePay>>());
      expect(repo.panggilanBuat, 1);
    });
  });

  group('TopUpMePayController', () {
    TopUpMePayController buat(_RepoMePay repo) =>
        TopUpMePayController(buat: BuatTopUp(repo), dompet: _dompet());

    test('bank pertama terpilih; tombol lanjut aktif hanya bila valid', () {
      final c = buat(_RepoMePay());
      expect(c.bank, 'bca');
      expect(c.bisaLanjut, isFalse);
      expect(c.galatNominal, isNull, reason: 'belum disentuh');

      c.ubahNominalDariTeks('500');
      expect(c.bisaLanjut, isFalse);
      expect(c.galatNominal, contains('Minimal'));

      c.pilihNominal(50000);
      expect(c.bisaLanjut, isTrue);
      expect(c.galatNominal, isNull);
    });

    test('lanjut memanggil server sekali walau ditekan dua kali', () async {
      final repo = _RepoMePay();
      final c = buat(repo)..pilihNominal(50000);

      final pertama = c.lanjut();
      final kedua = await c.lanjut();
      await pertama;

      expect(kedua, isNull, reason: 'permintaan ganda diabaikan');
      expect(repo.panggilanBuat, 1);
    });

    test('galat server tampil di pesanGalat', () async {
      final repo = _RepoMePay()..hasilBuat = const Gagal('Layanan bermasalah');
      final c = buat(repo)..pilihNominal(50000);
      await c.lanjut();
      expect(c.pesanGalat, 'Layanan bermasalah');
      expect(c.sedangMemproses, isFalse);
    });
  });

  group('BayarTopUpController', () {
    test('polling berhenti dan memberi sinyal saat berhasil', () async {
      final repo = _RepoMePay()
        ..antrianCek.addAll([
          Sukses(_trx(status: 'berhasil', saldoSesudah: 150000)),
        ]);
      final sebelum = SinyalMePay.saldoBerubah.value;
      final c = BayarTopUpController(
        transaksi: _trx(kedaluwarsa: DateTime.now().add(const Duration(minutes: 10))),
        cek: CekTopUp(repo),
      );

      await c.periksa();

      expect(c.berhasil, isTrue);
      expect(c.transaksi.saldoSesudah, 150000);
      expect(SinyalMePay.saldoBerubah.value, sebelum + 1);
      // Setelah berhasil, pengecekan lanjutan tidak lagi memanggil server.
      await c.periksa();
      expect(repo.panggilanCek, 1);
      c.dispose();
    });

    test('gangguan jaringan tidak menghentikan pemantauan', () async {
      final repo = _RepoMePay()
        ..antrianCek.addAll([
          const Gagal('Tidak ada koneksi', kode: 'NO_CONNECTION'),
          Sukses(_trx(status: 'berhasil')),
        ]);
      final c = BayarTopUpController(
        transaksi: _trx(kedaluwarsa: DateTime.now().add(const Duration(minutes: 10))),
        cek: CekTopUp(repo),
      );

      await c.periksa();
      expect(c.berhasil, isFalse);
      expect(c.pesanGalat, 'Tidak ada koneksi');

      await c.periksa();
      expect(c.berhasil, isTrue);
      expect(c.pesanGalat, isEmpty);
      c.dispose();
    });

    test('kedaluwarsa dihitung dari jam; status gagal dikenali', () {
      final sekarang = DateTime(2026, 12, 19, 10);
      final c = BayarTopUpController(
        transaksi: _trx(kedaluwarsa: sekarang.subtract(const Duration(seconds: 1))),
        cek: CekTopUp(_RepoMePay()),
        sekarang: () => sekarang,
      );
      expect(c.kedaluwarsa, isTrue);
      expect(c.aktifMenunggu, isFalse);
      c.dispose();

      final aktif = BayarTopUpController(
        transaksi: _trx(kedaluwarsa: sekarang.add(const Duration(minutes: 5))),
        cek: CekTopUp(_RepoMePay()),
        sekarang: () => sekarang,
      );
      expect(aktif.detikSisa, 300);
      expect(aktif.waktuSisa, '05:00');
      expect(aktif.aktifMenunggu, isTrue);
      aktif.dispose();
    });
  });

  group('MePayController', () {
    MePayController buat(_RepoMePay repo) => MePayController(
      muatDompet: MuatDompet(repo),
      muatRiwayat: MuatRiwayat(repo),
    );

    test('muat mengisi saldo dan halaman pertama riwayat', () async {
      final c = buat(_RepoMePay());
      await c.muat();
      expect(c.dompet!.saldo, 100000);
      expect(c.riwayat, hasLength(1));
      expect(c.adaLagi, isTrue);
      expect(c.keadaan, KeadaanMuat.berhasil);
    });

    test('muatLagi menambah halaman berikutnya hingga habis', () async {
      final c = buat(_RepoMePay());
      await c.muat();
      await c.muatLagi();
      expect(c.riwayat.map((t) => t.id), [1, 2]);
      expect(c.adaLagi, isFalse);
      await c.muatLagi(); // tidak ada halaman lagi
      expect(c.riwayat, hasLength(2));
    });

    test('muat senyap yang gagal mempertahankan saldo terakhir', () async {
      final repo = _RepoMePay();
      final c = buat(repo);
      await c.muatSaldo();
      repo.hasilDompet = const Gagal('offline', kode: 'NO_CONNECTION');

      await c.muatSaldo(senyap: true);
      expect(c.dompet!.saldo, 100000);
      expect(c.galat, isFalse);

      await c.muatSaldo();
      expect(c.galat, isTrue, reason: 'muat biasa menampilkan galat');
    });

    test('kosongkan membuang data akun sebelumnya', () async {
      final c = buat(_RepoMePay());
      await c.muat();
      c.kosongkan();
      expect(c.dompet, isNull);
      expect(c.riwayat, isEmpty);
    });
  });

  group('checkout dengan ME Pay', () {
    CheckoutPembayaranController kontrol(
      _RepoMePay repoMePay, {
      int total = 150000,
    }) => CheckoutPembayaranController(
      bayar: BayarSekarang(_RepoCheckout()),
      cekMidtrans: CekKesehatanMidtrans(_RepoCheckout()),
      alihkanKeCod: AlihkanKeCod(_RepoCheckout()),
      semuaMetode: [
        _metode(3, 'tunai_di_tempat'),
        _metode(2, 'me_pay'),
        _metode(1, 'midtrans'),
      ],
      alamat: Alamat(
        id: 'a1',
        serverId: 7,
        nama: 'Ani',
        label: 'Rumah',
        telepon: '0812',
        alamat: 'Jl. Contoh 1',
        kotaId: '17596',
        kotaNama: 'Sleman',
        provinsiNama: 'DIY',
      ),
      kurir: null,
      itemTerpilihIds: const [1],
      muatDompet: MuatDompet(repoMePay),
      totalTagihan: total,
    );

    test('urutan metode: Midtrans, ME Pay, lalu COD', () {
      final hasil = AturanPembayaran.tersedia([
        _metode(3, 'tunai_di_tempat'),
        _metode(2, 'me_pay'),
        _metode(1, 'midtrans'),
      ]);
      expect(hasil.map((m) => m.kode), [
        'midtrans',
        'me_pay',
        'tunai_di_tempat',
      ]);
    });

    test('pembayaran ME Pay → PembayaranMePayLunas (tanpa langkah bayar lagi)', () {
      final p = PesananDibuat.fromJson({
        'id': 5,
        'nomor_pesanan': 'ORD-1',
        'total': 1000,
      });
      expect(
        BayarSekarang.tentukanLanjutan('me_pay', p),
        isA<PembayaranMePayLunas>(),
      );
    });

    test('saldo kurang: kekurangan dihitung dan bayar ditolak lokal', () async {
      final repo = _RepoMePay()..hasilDompet = Sukses(_dompet(saldo: 40000));
      final c = kontrol(repo);
      await c.muatSaldoMePay();

      expect(c.adaMePay, isTrue);
      expect(c.kekuranganMePay, 110000);

      c.pilihMetode(c.metodeTersedia.firstWhere(AturanPembayaran.metodeMePay));
      final hasil = await c.bayar();
      expect(hasil, isA<Gagal<LanjutanPembayaran>>());
      expect((hasil as Gagal).kode, '409');
    });

    test('saldo cukup: tidak ada kekurangan', () async {
      final repo = _RepoMePay()..hasilDompet = Sukses(_dompet(saldo: 500000));
      final c = kontrol(repo);
      await c.muatSaldoMePay();
      expect(c.kekuranganMePay, 0);
    });

    test('saldo belum diketahui: server yang menjadi penentu', () {
      final c = kontrol(_RepoMePay());
      expect(c.kekuranganMePay, 0);
    });
  });

  group('KartuMePayRingkas', () {
    tearDown(() => StatePengguna.isLoggedInNotifier.value = false);

    Widget bungkus(MePayRepository repo) => MaterialApp(
      home: Scaffold(body: KartuMePayRingkas(repositori: repo)),
    );

    testWidgets('belum login: ajakan masuk, tanpa memanggil server', (
      tester,
    ) async {
      StatePengguna.isLoggedInNotifier.value = false;
      final repo = _RepoMePay();

      await tester.pumpWidget(bungkus(repo));
      await tester.pump();

      expect(find.text('Masuk untuk memakai ME Pay'), findsOneWidget);
      expect(find.byKey(const Key('tombol_topup_kartu')), findsNothing);
      expect(repo.panggilanDompet, 0);
    });

    testWidgets('sudah login: menampilkan saldo dan tombol Top Up', (
      tester,
    ) async {
      StatePengguna.isLoggedInNotifier.value = true;
      final repo = _RepoMePay()..hasilDompet = Sukses(_dompet(saldo: 275000));

      await tester.pumpWidget(bungkus(repo));
      await tester.pump();
      await tester.pump();

      expect(
        find.text(formatRupiah(275000)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('tombol_topup_kartu')), findsOneWidget);
    });

    testWidgets('saldo dimuat ulang saat ada sinyal perubahan', (tester) async {
      StatePengguna.isLoggedInNotifier.value = true;
      final repo = _RepoMePay()..hasilDompet = Sukses(_dompet(saldo: 10000));

      await tester.pumpWidget(bungkus(repo));
      await tester.pump();
      await tester.pump();
      expect(find.text(formatRupiah(10000)), findsOneWidget);

      repo.hasilDompet = Sukses(_dompet(saldo: 60000));
      SinyalMePay.beritahu();
      await tester.pump();
      await tester.pump();

      expect(find.text(formatRupiah(60000)), findsOneWidget);
    });

    testWidgets('keluar akun membuang saldo yang tampil', (tester) async {
      StatePengguna.isLoggedInNotifier.value = true;
      final repo = _RepoMePay();

      await tester.pumpWidget(bungkus(repo));
      await tester.pump();
      await tester.pump();
      expect(find.byKey(const Key('tombol_topup_kartu')), findsOneWidget);

      StatePengguna.isLoggedInNotifier.value = false;
      await tester.pump();

      expect(find.text('Masuk untuk memakai ME Pay'), findsOneWidget);
      expect(find.byKey(const Key('tombol_topup_kartu')), findsNothing);
    });
  });
}
