import 'package:fashion_store/core/hasil.dart';
import 'package:fashion_store/fitur/retur/domain/aturan_retur.dart';
import 'package:fashion_store/fitur/retur/domain/retur_repository.dart';
import 'package:fashion_store/fitur/retur/domain/usecases/ajukan_retur.dart';
import 'package:fashion_store/fitur/retur/presentation/retur_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repo implements ReturRepository {
  Hasil<String> hasil = const Sukses('Pengajuan retur diterima.');
  Map<String, Object?> terakhir = {};
  int panggilan = 0;

  @override
  Future<Hasil<String>> ajukan({
    required int pesananId,
    required String alasan,
    required String keterangan,
    required String namaBank,
    required String nomorRekening,
    required String namaPemilikRekening,
  }) async {
    panggilan++;
    terakhir = {
      'id': pesananId,
      'alasan': alasan,
      'keterangan': keterangan,
      'bank': namaBank,
      'rekening': nomorRekening,
      'pemilik': namaPemilikRekening,
    };
    return hasil;
  }
}

ReturController _buat(_Repo r) =>
    ReturController(pesananId: 9, ajukan: AjukanRetur(r));

Future<Hasil<String>> _kirim(ReturController c) => c.kirim(
  keterangan: '  Jahitan lepas di lengan  ',
  namaBank: ' BCA ',
  nomorRekening: ' 1234567890 ',
  namaPemilikRekening: ' Budi ',
);

void main() {
  group('AturanRetur', () {
    test('wajib', () {
      expect(AturanRetur.wajib(null, 'x'), 'x');
      expect(AturanRetur.wajib('  ', 'x'), 'x');
      expect(AturanRetur.wajib('BCA', 'x'), isNull);
    });

    test('keterangan minimal 10 karakter (setelah dipangkas)', () {
      expect(AturanRetur.validasiKeterangan(null), isNotNull);
      expect(AturanRetur.validasiKeterangan('   pendek  '), isNotNull);
      expect(AturanRetur.validasiKeterangan('1234567890'), isNull);
    });

    test('rekening minimal 6 digit', () {
      expect(AturanRetur.validasiRekening(null), isNotNull);
      expect(AturanRetur.validasiRekening('12345'), isNotNull);
      expect(AturanRetur.validasiRekening('123456'), isNull);
    });

    test('petakanGalat: pesan pertama tiap kolom, abaikan bentuk lain', () {
      final peta = AturanRetur.petakanGalat({
        'alasan': ['Alasan tidak valid', 'lain'],
        'nama_bank': 'bukan list',
        'keterangan': [],
      });
      expect(peta, {'alasan': 'Alasan tidak valid'});
      expect(AturanRetur.petakanGalat(null), isEmpty);
    });
  });

  group('ReturController', () {
    test(
      'kirim sukses: data dipangkas, id pesanan dan alasan diteruskan',
      () async {
        final repo = _Repo();
        final c = _buat(repo)..pilihAlasan('barang_rusak');

        final hasil = await _kirim(c);

        expect((hasil as Sukses<String>).data, 'Pengajuan retur diterima.');
        expect(repo.terakhir, {
          'id': 9,
          'alasan': 'barang_rusak',
          'keterangan': 'Jahitan lepas di lengan',
          'bank': 'BCA',
          'rekening': '1234567890',
          'pemilik': 'Budi',
        });
        expect(c.sedangMengirim, isFalse);
        expect(c.galatServer, isEmpty);
      },
    );

    test('sedangMengirim aktif selama proses', () async {
      final c = _buat(_Repo())..pilihAlasan('x');
      final status = <bool>[];
      c.addListener(() => status.add(c.sedangMengirim));
      await _kirim(c);
      expect(status, [true, false]);
    });

    test('gagal dengan galat validasi: dipetakan per kolom', () async {
      final repo = _Repo()
        ..hasil = const Gagal(
          'Data tidak valid',
          kode: '422',
          errors: {
            'nomor_rekening': ['Nomor rekening tidak valid'],
          },
        );
      final c = _buat(repo)..pilihAlasan('x');

      final hasil = await _kirim(c);

      expect((hasil as Gagal<String>).pesan, 'Data tidak valid');
      expect(c.galatServer, {'nomor_rekening': 'Nomor rekening tidak valid'});

      c.bersihkanGalat();
      expect(c.galatServer, isEmpty);
    });

    test('gagal tanpa galat per kolom: galatServer kosong', () async {
      final repo = _Repo()..hasil = const Gagal('Retur sudah diajukan');
      final c = _buat(repo)..pilihAlasan('x');
      await _kirim(c);
      expect(c.galatServer, isEmpty);
      expect(c.sedangMengirim, isFalse);
    });

    test('dispose saat mengirim tidak melempar', () async {
      final c = _buat(_Repo())..pilihAlasan('x');
      final f = _kirim(c);
      c.dispose();
      await f;
    });
  });
}
