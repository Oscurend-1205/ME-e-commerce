import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/enums.dart';
import 'package:fashion_store/fitur/checkout/domain/aturan_pembayaran.dart';
import 'package:fashion_store/fitur/checkout/domain/asal_pengiriman.dart';
import 'package:fashion_store/fitur/checkout/domain/checkout_repository.dart';
import 'package:fashion_store/fitur/checkout/domain/lanjutan_pembayaran.dart';
import 'package:fashion_store/fitur/checkout/domain/promo_dipakai.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/cek_kode_promo.dart';
import 'package:fashion_store/fitur/checkout/domain/opsi_ongkir.dart';
import 'package:fashion_store/fitur/checkout/domain/permintaan_checkout.dart';
import 'package:fashion_store/fitur/checkout/domain/pesanan_dibuat.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/alihkan_ke_cod.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/bayar_sekarang.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/cek_kesehatan_midtrans.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/cek_ongkir_tujuan.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/hitung_estimasi_checkout.dart';
import 'package:fashion_store/fitur/checkout/domain/usecases/muat_ringkasan_checkout.dart';
import 'package:fashion_store/fitur/checkout/presentation/checkout_pembayaran_controller.dart';
import 'package:fashion_store/fitur/checkout/presentation/checkout_pengiriman_controller.dart';
import 'package:fashion_store/fitur/checkout/presentation/checkout_ringkasan_controller.dart';
import 'package:fashion_store/models/alamat.dart';
import 'package:fashion_store/models/estimasi_checkout.dart';
import 'package:fashion_store/models/keranjang.dart';
import 'package:fashion_store/models/kurir.dart';
import 'package:fashion_store/models/metode_pembayaran.dart';
import 'package:flutter_test/flutter_test.dart';

ItemKeranjang _item(int id, {int jumlah = 1}) => ItemKeranjang(
  id: id,
  produkId: id,
  varianId: 1,
  namaProduk: 'P$id',
  ukuran: 'M',
  warna: 'Hitam',
  hargaSatuan: 100000,
  jumlah: jumlah,
  subtotalItem: 100000 * jumlah,
);

Kurir _kurir(int id, int tarif, {bool rajaOngkir = false}) => Kurir(
  id: id,
  nama: 'Kurir $id',
  wilayah: 'Semua',
  tarif: tarif,
  estimasi: '2 hari',
  isRajaOngkir: rajaOngkir,
);

MetodePembayaran _metode(int id, String kode) =>
    MetodePembayaran(id: id, kode: kode, nama: kode);

Alamat _alamat({String? kotaId = '17596', int? serverId = 7}) => Alamat(
  id: 'a1',
  serverId: serverId,
  nama: 'Ani',
  label: 'Rumah',
  telepon: '0812',
  alamat: 'Jl. Contoh 1',
  kotaId: kotaId,
  kotaNama: 'Sleman',
  provinsiNama: 'DIY',
);

class _Repo implements CheckoutRepository {
  List<ItemKeranjang> tas = [_item(1, jumlah: 2), _item(2), _item(3)];
  Hasil<List<Kurir>> hasilKurir = Sukses([_kurir(1, 10000)]);
  Hasil<List<MetodePembayaran>> hasilMetode = Sukses([
    _metode(1, 'midtrans'),
    _metode(2, 'tunai_di_tempat'),
  ]);
  Hasil<OpsiOngkir> hasilOngkir = Sukses(
    OpsiOngkir(
      kurir: [
        _kurir(9, 30000, rajaOngkir: true),
        _kurir(8, 20000, rajaOngkir: true),
      ],
      estimasiJarak: false,
    ),
  );
  Hasil<EstimasiCheckout> hasilEstimasi = const Sukses(
    EstimasiCheckout(subtotal: 400000, ongkir: 20000, total: 420000),
  );
  Hasil<Map<String, dynamic>> hasilPesanan = const Sukses({
    'id': 5,
    'nomor_pesanan': 'ME-5',
    'total': 420000,
    'snap_token': 'tok',
  });
  Hasil<Map<String, dynamic>?> hasilStatus = const Sukses({'tersedia': true});
  Hasil<Map<String, dynamic>?> hasilCod = const Sukses({'id': 5});

  PermintaanCheckout? permintaanTerakhir;
  int panggilanEstimasi = 0;
  int? kurirEstimasiTerakhir;

  @override
  Future<AsalPengiriman?> asalPengiriman() async => null;

  @override
  Future<int> biayaPenanganan() async => 5000;

  @override
  Future<Hasil<PromoDipakai>> cekPromo({
    required String kode,
    required List<int> itemIds,
  }) async => kode == 'ASIKINAJA'
      ? const Sukses(PromoDipakai(kode: 'ASIKINAJA', diskon: 120000))
      : const Gagal('Kode promo tidak ditemukan.');

  @override
  Future<Hasil<DataKeranjang>> keranjang() async =>
      Sukses(DataKeranjang(items: tas, subtotal: 0));

  @override
  Future<Hasil<List<Kurir>>> kurir() async => hasilKurir;

  @override
  Future<Hasil<List<MetodePembayaran>>> metodePembayaran() async => hasilMetode;

  @override
  Future<Hasil<OpsiOngkir>> opsiOngkir({
    required String kotaId,
    required int beratGram,
    required String namaTujuan,
    double? latitude,
    double? longitude,
    required int fallbackKurirId,
  }) async => hasilOngkir;

  @override
  Future<Hasil<EstimasiCheckout>> estimasi({
    required int kurirId,
    required List<int> itemIds,
    int? alamatId,
    int? ongkirRajaOngkir,
    String? kodePromo,
  }) async {
    panggilanEstimasi++;
    kurirEstimasiTerakhir = kurirId;
    return hasilEstimasi;
  }

  @override
  Future<Hasil<Map<String, dynamic>>> buatPesanan(PermintaanCheckout p) async {
    permintaanTerakhir = p;
    return hasilPesanan;
  }

  @override
  Future<Hasil<Map<String, dynamic>?>> statusMidtrans() async => hasilStatus;

  @override
  Future<Hasil<Map<String, dynamic>?>> alihkanKeCod(
    int pesananId, {
    required String alasan,
  }) async => hasilCod;
}

CheckoutPembayaranController _pembayaran(
  _Repo repo, {
  List<MetodePembayaran>? metode,
  Alamat? alamat,
  Kurir? kurir,
  bool kemas = false,
  String ucapan = '',
}) => CheckoutPembayaranController(
  bayar: BayarSekarang(repo),
  cekMidtrans: CekKesehatanMidtrans(repo),
  alihkanKeCod: AlihkanKeCod(repo),
  semuaMetode:
      metode ?? [_metode(1, 'midtrans'), _metode(2, 'tunai_di_tempat')],
  alamat: alamat ?? _alamat(),
  kurir: kurir,
  itemTerpilihIds: const [1, 2],
  kemasHadiah: kemas,
  kartuUcapan: ucapan,
  kunciIdempoten: 'kunci-tes',
);

void main() {
  group('AturanPembayaran', () {
    test('hanya midtrans dan COD yang tersedia', () {
      final hasil = AturanPembayaran.tersedia([
        _metode(1, 'midtrans'),
        _metode(2, 'tunai_di_tempat'),
        _metode(3, 'transfer_bank'),
        _metode(4, ' COD '),
      ]);
      expect(hasil.map((m) => m.id), [1, 2, 4]);
    });

    test('COD melebihi batas 2.500.000', () {
      final cod = _metode(2, 'tunai_di_tempat');
      expect(AturanPembayaran.codMelebihiBatas(cod, 2500000), isFalse);
      expect(AturanPembayaran.codMelebihiBatas(cod, 2500001), isTrue);
      expect(
        AturanPembayaran.codMelebihiBatas(_metode(1, 'midtrans'), 9000000),
        isFalse,
      );
    });
  });

  group('BayarSekarang.tentukanLanjutan', () {
    PesananDibuat pesanan(Map<String, dynamic> j) => PesananDibuat.fromJson({
      'id': 1,
      'nomor_pesanan': 'X',
      'total': 1,
      ...j,
    });

    test('COD → konfirmasi', () {
      expect(
        BayarSekarang.tentukanLanjutan('tunai_di_tempat', pesanan({})),
        isA<KonfirmasiCod>(),
      );
    });

    test('Midtrans dengan token → buka pembayaran', () {
      expect(
        BayarSekarang.tentukanLanjutan(
          'midtrans',
          pesanan({'snap_token': 't'}),
        ),
        isA<BukaPembayaran>(),
      );
    });

    test('Midtrans tanpa token atau dengan galat → fallback COD', () {
      final tanpaToken = BayarSekarang.tentukanLanjutan(
        'midtrans',
        pesanan({}),
      );
      expect(tanpaToken, isA<FallbackMidtrans>());

      final denganGalat = BayarSekarang.tentukanLanjutan(
        'midtrans',
        pesanan({'snap_token': 't', 'error_midtrans': 'gagal'}),
      );
      expect((denganGalat as FallbackMidtrans).pesanError, 'gagal');
    });

    test('metode tak dikenal → tidak dikenali', () {
      expect(
        BayarSekarang.tentukanLanjutan('lain', pesanan({})),
        isA<PembayaranTidakDikenali>(),
      );
    });
  });

  group('PermintaanCheckout', () {
    test('catatan gabungan dan data RajaOngkir', () {
      final p = PermintaanCheckout(
        alamat: _alamat(),
        kurir: _kurir(9, 30000, rajaOngkir: true),
        metode: _metode(1, 'midtrans'),
        itemKeranjangIds: const [1],
        kunciIdempoten: 'k',
        kemasHadiah: true,
        kartuUcapan: 'Selamat',
      );
      expect(p.catatan, 'Kemas sebagai hadiah\nKartu ucapan: Selamat');
      expect(p.ongkirRajaOngkir, 30000);
      expect(p.kurirLayanan, startsWith('Kurir 9'));
    });

    test('kurir toko tidak mengirim tarif RajaOngkir', () {
      final p = PermintaanCheckout(
        alamat: _alamat(),
        kurir: _kurir(1, 10000),
        metode: _metode(1, 'midtrans'),
        itemKeranjangIds: const [1],
        kunciIdempoten: 'k',
      );
      expect(p.ongkirRajaOngkir, isNull);
      expect(p.kurirLayanan, isNull);
    });
  });

  group('Langkah 1 — ringkasan', () {
    test(
      'kode promo mengurangi total; kode salah ditolak; lepas mengembalikan',
      () async {
        final repo = _Repo();
        final c = CheckoutRingkasanController(
          muat: MuatRingkasanCheckout(repo),
          itemTerpilihIds: const [1, 2],
          cekPromo: CekKodePromo(repo),
        );
        await c.muat();

        expect(await c.pasangPromo('salah'), 'Kode promo tidak ditemukan.');
        expect(c.promo, isNull);
        expect(c.total, 305000);

        expect(await c.pasangPromo(' asikinaja '), isNull);
        expect(c.promo!.kode, 'ASIKINAJA');
        expect(c.diskon, 120000);
        expect(c.total, 185000); // 300.000 - 120.000 + 5.000

        c.lepasPromo();
        expect(c.total, 305000);
      },
    );

    test('hanya item terpilih; subtotal dihitung ulang', () async {
      final c = CheckoutRingkasanController(
        muat: MuatRingkasanCheckout(_Repo()),
        itemTerpilihIds: const [1, 2],
      );
      await c.muat();
      expect(c.keadaan, KeadaanMuat.berhasil);
      expect(c.data!.items.map((i) => i.id), [1, 2]);
      expect(c.data!.subtotal, 300000);
      expect(c.biayaPenanganan, 5000);
      expect(c.total, 305000);
      expect(c.jumlahItem, 3);
    });

    test('tidak ada item terpilih → kosong', () async {
      final c = CheckoutRingkasanController(
        muat: MuatRingkasanCheckout(_Repo()),
        itemTerpilihIds: const [99],
      );
      await c.muat();
      expect(c.keadaan, KeadaanMuat.kosong);
    });

    test('galat salah satu sumber → galat dengan pesannya', () async {
      final repo = _Repo()..hasilKurir = const Gagal('Kurir gagal');
      final c = CheckoutRingkasanController(
        muat: MuatRingkasanCheckout(repo),
        itemTerpilihIds: const [1],
      );
      await c.muat();
      expect(c.keadaan, KeadaanMuat.galat);
      expect(c.pesanGalat, 'Kurir gagal');
    });
  });

  group('Langkah 2 — pengiriman', () {
    CheckoutPengirimanController buat(_Repo repo, {Alamat? utama}) =>
        CheckoutPengirimanController(
          cekOngkir: CekOngkirTujuan(repo),
          hitungEstimasi: HitungEstimasiCheckout(repo),
          dataKeranjang: DataKeranjang(items: repo.tas, subtotal: 0),
          itemTerpilihIds: const [1, 2],
          kurirToko: [_kurir(1, 10000)],
          bukuAlamat: () => [?utama],
          alamatUtama: () => utama,
        );

    test(
      'mulai: ongkir real-time memilih yang termurah lalu mengestimasi',
      () async {
        final repo = _Repo();
        final c = buat(repo, utama: _alamat());
        c.mulai();
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(c.kurirTerpilih!.id, 8); // 20.000 lebih murah dari 30.000
        expect(c.pesanOngkir, contains('real-time'));
        expect(c.keadaanEstimasi, KeadaanMuat.berhasil);
        expect(c.estimasi!.total, 420000);
        expect(repo.kurirEstimasiTerakhir, 8);
      },
    );

    test('alamat tanpa kota: pakai kurir toko dan beri petunjuk', () async {
      final c = buat(_Repo(), utama: _alamat(kotaId: null));
      c.mulai();
      await Future<void>.delayed(Duration.zero);

      expect(c.kurirTerpilih!.id, 1);
      expect(c.pesanOngkir, contains('belum memiliki kota'));
    });

    test('ongkir gagal: kembali ke tarif toko', () async {
      final repo = _Repo()..hasilOngkir = const Gagal('x');
      final c = buat(repo, utama: _alamat());
      c.mulai();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(c.daftarKurirAktif.single.id, 1);
      expect(c.pesanOngkir, 'Menggunakan tarif kurir standar toko.');
    });

    test('estimasi gagal memetakan jenis galat', () async {
      final repo = _Repo()
        ..hasilEstimasi = const Gagal('Stok habis', kode: '409');
      final c = buat(repo, utama: _alamat(kotaId: null));
      await c.muatEstimasi();
      c.kurirTerpilih = _kurir(1, 10000);
      await c.muatEstimasi();

      expect(c.keadaanEstimasi, KeadaanMuat.galat);
      expect(c.jenisGalatEstimasi, JenisGalat.bentrok409);
      expect(c.pesanTampilanGalatEstimasi, 'Stok habis');
    });

    test('alamat sekali pakai tidak masuk buku alamat server', () async {
      final repo = _Repo();
      final c = buat(repo);
      final sekali = _alamat(serverId: null);
      c.alamatDitambah(sekali);

      expect(c.alamatSekaliPakai(sekali), isTrue);
      expect(c.daftarAlamat, contains(sekali));
      expect(c.alamatTerpilih, sekali);
    });

    test('berat dihitung 500 g per barang, minimal satu', () {
      expect(CekOngkirTujuan.beratTotalGram(3), 1500);
      expect(CekOngkirTujuan.beratTotalGram(0), 500);
    });
  });

  group('Langkah 3 — pembayaran', () {
    test('metode pertama terpilih; kosong bila tidak ada metode tersedia', () {
      final repo = _Repo();
      expect(_pembayaran(repo).metodeTerpilih!.kode, 'midtrans');
      final kosong = _pembayaran(repo, metode: [_metode(3, 'transfer')]);
      expect(kosong.tanpaMetode, isTrue);
    });

    test('Midtrans gangguan: otomatis pilih COD', () async {
      final repo = _Repo()
        ..hasilStatus = const Sukses({'tersedia': false, 'pesan': 'Gangguan'});
      final c = _pembayaran(repo);
      await c.mulai();

      expect(c.midtransGangguan, isTrue);
      expect(c.pesanGangguanMidtrans, 'Gangguan');
      expect(c.metodeTerpilih!.kode, 'tunai_di_tempat');
    });

    test('bayar sukses: kirim data lengkap dan beri lanjutan', () async {
      final repo = _Repo();
      final c = _pembayaran(
        repo,
        kurir: _kurir(9, 30000, rajaOngkir: true),
        kemas: true,
        ucapan: 'Halo',
      );

      final hasil = await c.bayar();

      expect(hasil, isA<Sukses<LanjutanPembayaran>>());
      expect((hasil as Sukses<LanjutanPembayaran>).data, isA<BukaPembayaran>());
      expect(c.keadaan, KeadaanMuat.berhasil);
      final p = repo.permintaanTerakhir!;
      expect(p.kunciIdempoten, 'kunci-tes');
      expect(p.itemKeranjangIds, [1, 2]);
      expect(p.catatan, contains('Kartu ucapan: Halo'));
      expect(p.ongkirRajaOngkir, 30000);
    });

    test(
      'galat validasi 422 dipetakan per kolom dan dibersihkan saat ganti metode',
      () async {
        final repo = _Repo()
          ..hasilPesanan = const Gagal(
            'Data tidak valid',
            kode: '422',
            errors: {
              'alamat': ['Alamat wajib'],
              'item_keranjang_ids.0': ['Item salah'],
            },
          );
        final c = _pembayaran(repo);

        await c.bayar();

        expect(c.keadaan, KeadaanMuat.galat);
        expect(c.kodeGalat, '422');
        expect(c.pesanErrorUntuk({'alamat'}), 'Alamat wajib');
        expect(
          c.errorsValidasi.keys,
          containsAll(['alamat', 'item_keranjang_ids']),
        );

        c.pilihMetode(_metode(2, 'tunai_di_tempat'));
        expect(c.errorsValidasi, isEmpty);
        expect(c.keadaan, KeadaanMuat.berhasil);
      },
    );

    test('galat 409 tidak mengisi galat validasi', () async {
      final repo = _Repo()
        ..hasilPesanan = const Gagal('Stok tidak cukup', kode: '409');
      final c = _pembayaran(repo);

      final hasil = await c.bayar();

      expect(hasil, isA<Gagal<LanjutanPembayaran>>());
      expect(c.kodeGalat, '409');
      expect(c.errorsValidasi, isEmpty);
    });

    test('alihkan ke COD berhasil/gagal mengatur keadaan', () async {
      final repo = _Repo();
      final c = _pembayaran(repo);
      expect(await c.alihkanKeCod(5), isA<Sukses<Map<String, dynamic>?>>());
      expect(c.keadaan, KeadaanMuat.berhasil);

      repo.hasilCod = const Gagal('Gagal');
      await c.alihkanKeCod(5);
      expect(c.keadaan, KeadaanMuat.galat);
    });

    test('petakanErrorsValidasi menggabungkan pesan kolom yang sama', () {
      final peta = CheckoutPembayaranController.petakanErrorsValidasi({
        'item_keranjang_ids.0': ['a'],
        'item_keranjang_ids.1': 'b',
      });
      expect(peta, {'item_keranjang_ids': 'a\nb'});
    });
  });
}
