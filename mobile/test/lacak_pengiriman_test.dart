import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/lacak_pengiriman/domain/aturan_lacak_pengiriman.dart';
import 'package:fashion_store/fitur/lacak_pengiriman/domain/lacak_pengiriman_repository.dart';
import 'package:fashion_store/fitur/lacak_pengiriman/domain/usecases/muat_ulang_pesanan.dart';
import 'package:fashion_store/fitur/lacak_pengiriman/presentation/lacak_pengiriman_controller.dart';
import 'package:fashion_store/models/pesanan.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

Pesanan _p(
  String status, {
  String? resi,
  String? kurir,
  int indeks = 0,
  List<TitikPemberhentian> rute = const [],
  String alamat = 'Jl. Contoh, Surabaya',
}) => Pesanan(
  id: 7,
  nomorPesanan: 'ME-7',
  status: status,
  subtotal: 100000,
  ongkir: 10000,
  total: 110000,
  namaPenerima: 'Ani',
  alamat: alamat,
  nomorResi: resi,
  namaKurir: kurir,
  indeksPemberhentian: indeks,
  rutePemberhentian: rute,
);

const _titik = [
  TitikPemberhentian(
    nama: 'Gudang',
    kota: 'Bandung',
    lat: -6.9,
    lng: 107.6,
    keterangan: 'Paket diambil',
    waktu: '08:00',
  ),
  TitikPemberhentian(
    nama: 'Hub',
    kota: '',
    lat: -7.0,
    lng: 108.0,
    keterangan: 'Transit',
  ),
  TitikPemberhentian(
    nama: 'Tujuan',
    kota: 'Malang',
    lat: -7.9,
    lng: 112.6,
    keterangan: 'Tiba',
  ),
];

class _Repo implements LacakPengirimanRepository {
  Hasil<Pesanan> hasil = Sukses(_p('dikirim'));
  int panggilan = 0;

  @override
  Future<Hasil<Pesanan>> rincian(int id) async {
    panggilan++;
    return hasil;
  }
}

LacakPengirimanController _buat(
  _Repo repo, {
  Pesanan? awal,
  Listenable? sinyal,
  Duration interval = const Duration(hours: 1),
}) => LacakPengirimanController(
  pesananAwal: awal ?? _p('diproses'),
  muat: MuatUlangPesanan(repo),
  sinyal: sinyal,
  intervalPolling: interval,
);

void main() {
  group('AturanLacakPengiriman', () {
    test('deteksiKoordinatTujuan: kota dikenal dan bawaan', () {
      expect(
        AturanLacakPengiriman.deteksiKoordinatTujuan('Jl. A, SURABAYA').kota,
        'Surabaya',
      );
      expect(
        AturanLacakPengiriman.deteksiKoordinatTujuan('Jogja kota').kota,
        'DI Yogyakarta',
      );
      expect(
        AturanLacakPengiriman.deteksiKoordinatTujuan('entah di mana').kota,
        'Alamat Tujuan',
      );
    });

    test('progresRute: berdasar rute, lalu berdasar status', () {
      expect(
        AturanLacakPengiriman.progresRute(
          _p('dikirim', rute: _titik, indeks: 1),
        ),
        0.5,
      );
      expect(
        AturanLacakPengiriman.progresRute(
          _p('dikirim', rute: _titik, indeks: 9),
        ),
        1.0,
      );
      expect(AturanLacakPengiriman.progresRute(_p('selesai')), 1.0);
      expect(AturanLacakPengiriman.progresRute(_p('dikirim')), 0.52);
      expect(AturanLacakPengiriman.progresRute(_p('diproses')), 0.12);
      expect(AturanLacakPengiriman.progresRute(_p('menunggu')), 0.04);
    });

    test('judul, tooltip truk, dan tahap aktif', () {
      expect(AturanLacakPengiriman.judulAppBar(_p('selesai')), 'Pesanan tiba');
      expect(
        AturanLacakPengiriman.judulAppBar(_p('dikirim')),
        'Sedang dikirim',
      );
      expect(
        AturanLacakPengiriman.judulAppBar(_p('diproses')),
        'Sedang dikemas',
      );
      expect(
        AturanLacakPengiriman.judulAppBar(_p('dibatalkan')),
        'Pesanan dibatalkan',
      );
      expect(
        AturanLacakPengiriman.judulAppBar(_p('apa saja')),
        'Menunggu pengiriman',
      );
      expect(
        AturanLacakPengiriman.labelTooltipTruk(
          _p('dikirim', rute: _titik, indeks: 1),
        ),
        'Hub',
      );
      expect(
        AturanLacakPengiriman.labelTooltipTruk(_p('dikirim')),
        'Menuju alamatmu',
      );
      expect(AturanLacakPengiriman.labelTooltipTruk(_p('x')), 'Menunggu kurir');
      expect(AturanLacakPengiriman.tahapAktif(_p('selesai')), 3);
      expect(AturanLacakPengiriman.tahapAktif(_p('dikirim')), 2);
      expect(AturanLacakPengiriman.tahapAktif(_p('diproses')), 1);
    });

    test('estimasiTiba: 1-2 hari dari sekarang, selesai = sudah diterima', () {
      final sekarang = DateTime(2026, 1, 31);
      expect(
        AturanLacakPengiriman.estimasiTiba(_p('dikirim'), sekarang),
        '1 Feb – 2 Feb',
      );
      expect(
        AturanLacakPengiriman.estimasiTiba(_p('selesai'), sekarang),
        'Paket telah diterima di alamat tujuan',
      );
    });

    test('bangunTimeline dari rute: terbaru di atas', () {
      final t = AturanLacakPengiriman.bangunTimeline(
        _p('dikirim', rute: _titik, indeks: 1),
        'Malang',
      );
      expect(t.length, 2);
      expect(t.first.waktu, 'Saat ini');
      expect(t.first.keterangan, 'Hub — Transit');
      expect(t.first.aktif, isTrue);
      expect(t.last.waktu, '08:00');
      expect(t.last.keterangan, 'Gudang (Bandung) — Paket diambil');
      expect(t.last.aktif, isFalse);
    });

    test('bangunTimeline tanpa rute mengikuti status', () {
      final selesai = AturanLacakPengiriman.bangunTimeline(
        _p('selesai', kurir: 'JNE'),
        'Surabaya',
      );
      expect(selesai.map((e) => e.waktu), [
        'Tiba',
        'Dalam perjalanan',
        'Dikemas',
        'Dibuat',
      ]);
      expect(selesai.first.keterangan, contains('Ani di Surabaya'));
      expect(selesai[1].keterangan, contains('via JNE'));
      expect(selesai[1].aktif, isFalse);

      final dikirim = AturanLacakPengiriman.bangunTimeline(_p('dikirim'), 'X');
      expect(dikirim[0].aktif, isTrue);
      expect(dikirim[0].keterangan, contains('via Kurir Toko ME'));

      final baru = AturanLacakPengiriman.bangunTimeline(_p('menunggu'), 'X');
      expect(baru.length, 1);
      expect(baru.single.aktif, isTrue);
      expect(baru.single.keterangan, contains('ME-7'));

      final proses = AturanLacakPengiriman.bangunTimeline(_p('diproses'), 'X');
      expect(proses.map((e) => e.aktif), [true, false]);
    });

    test('adaPerubahan: status, indeks, panjang rute, resi, kurir', () {
      final a = _p('dikirim', resi: 'R1', kurir: 'K');
      expect(
        AturanLacakPengiriman.adaPerubahan(
          a,
          _p('dikirim', resi: 'R1', kurir: 'K'),
        ),
        isFalse,
      );
      expect(
        AturanLacakPengiriman.adaPerubahan(
          a,
          _p('selesai', resi: 'R1', kurir: 'K'),
        ),
        isTrue,
      );
      expect(
        AturanLacakPengiriman.adaPerubahan(
          a,
          _p('dikirim', resi: 'R2', kurir: 'K'),
        ),
        isTrue,
      );
      expect(
        AturanLacakPengiriman.adaPerubahan(
          a,
          _p('dikirim', resi: 'R1', kurir: 'L'),
        ),
        isTrue,
      );
      expect(
        AturanLacakPengiriman.adaPerubahan(
          a,
          _p('dikirim', resi: 'R1', kurir: 'K', indeks: 1),
        ),
        isTrue,
      );
      expect(
        AturanLacakPengiriman.adaPerubahan(
          a,
          _p('dikirim', resi: 'R1', kurir: 'K', rute: _titik),
        ),
        isTrue,
      );
    });

    test('fotoProdukPertama: null bila tanpa detail', () {
      expect(
        AturanLacakPengiriman.fotoProdukPertama(_p('x'), 'https://s'),
        isNull,
      );
    });

    test(
      'fotoProdukPertama: absolut dipakai apa adanya, relatif diberi basis',
      () {
        Pesanan dengan(String? gambar) => Pesanan(
          id: 1,
          nomorPesanan: 'ME-1',
          status: 'x',
          subtotal: 1,
          ongkir: 0,
          total: 1,
          namaPenerima: 'A',
          alamat: 'B',
          detail: [
            DetailPesanan(
              id: 1,
              namaProduk: 'P',
              ukuran: 'M',
              warna: 'Hitam',
              hargaSatuan: 1,
              jumlah: 1,
              subtotal: 1,
              gambar: gambar,
            ),
          ],
        );
        expect(
          AturanLacakPengiriman.fotoProdukPertama(
            dengan('http://a/b.jpg'),
            'https://s',
          ),
          'http://a/b.jpg',
        );
        expect(
          AturanLacakPengiriman.fotoProdukPertama(
            dengan('p/b.jpg'),
            'https://s',
          ),
          'https://s/p/b.jpg',
        );
        expect(
          AturanLacakPengiriman.fotoProdukPertama(dengan(''), 'https://s'),
          isNull,
        );
        expect(
          AturanLacakPengiriman.fotoProdukPertama(dengan(null), 'https://s'),
          isNull,
        );
      },
    );
  });

  group('LacakPengirimanController', () {
    test('mulai: muat non-senyap mengganti pesanan dan memberi tahu', () async {
      final repo = _Repo();
      final c = _buat(repo);
      var n = 0;
      c.addListener(() => n++);
      c.mulai();
      expect(c.sedangMuatUlang, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(c.sedangMuatUlang, isFalse);
      expect(c.pesananAktif.status, 'dikirim');
      expect(n, 2); // mulai + selesai
      c.dispose();
    });

    test('gagal: pesanan lama dipertahankan, indikator mati', () async {
      final repo = _Repo()..hasil = const Gagal('offline');
      final c = _buat(repo);
      c.mulai();
      await Future<void>.delayed(Duration.zero);
      expect(c.sedangMuatUlang, isFalse);
      expect(c.pesananAktif.status, 'diproses');
      c.dispose();
    });

    test(
      'senyap tanpa perubahan tidak memberi tahu; dengan perubahan memberi tahu',
      () async {
        final repo = _Repo()..hasil = Sukses(_p('diproses'));
        final c = _buat(repo);
        var n = 0;
        c.addListener(() => n++);
        await c.muatUlang(senyap: true);
        expect(n, 0);

        repo.hasil = Sukses(_p('dikirim'));
        await c.muatUlang(senyap: true);
        expect(n, 1);
        expect(c.pesananAktif.status, 'dikirim');
        c.dispose();
      },
    );

    test('pemuatan bersamaan diabaikan', () async {
      final repo = _Repo();
      final c = _buat(repo);
      final a = c.muatUlang();
      final b = c.muatUlang();
      await Future.wait([a, b]);
      expect(repo.panggilan, 1);
      c.dispose();
    });

    test('sinyal FCM memicu muat senyap; dispose melepas listener', () async {
      final repo = _Repo();
      final sinyal = ValueNotifier<int>(0);
      final c = _buat(repo, sinyal: sinyal);
      c.mulai();
      await Future<void>.delayed(Duration.zero);
      final awal = repo.panggilan;

      sinyal.value++;
      await Future<void>.delayed(Duration.zero);
      expect(repo.panggilan, awal + 1);

      c.dispose();
      sinyal.value++;
      await Future<void>.delayed(Duration.zero);
      expect(repo.panggilan, awal + 1);
    });

    test('polling berkala berhenti setelah dispose', () async {
      final repo = _Repo();
      final c = _buat(repo, interval: const Duration(milliseconds: 20));
      c.mulai();
      await Future<void>.delayed(const Duration(milliseconds: 90));
      expect(repo.panggilan, greaterThanOrEqualTo(3));
      c.dispose();
      final setelah = repo.panggilan;
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(repo.panggilan, setelah);
    });

    test('hasil yang tiba setelah dispose tidak memberi tahu', () async {
      final repo = _Repo();
      final c = _buat(repo);
      var n = 0;
      c.addListener(() => n++);
      final f = c.muatUlang();
      c.dispose();
      await f;
      expect(n, 1); // hanya notifikasi awal "memuat"
    });
  });
}
