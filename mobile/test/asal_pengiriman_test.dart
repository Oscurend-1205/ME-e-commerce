import 'package:fashion_store/fitur/checkout/domain/asal_pengiriman.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('label hanya kecamatan, kota, provinsi (Title Case)', () {
    final a = AsalPengiriman.dariJson({
      'nama_kecamatan': 'GAMBIR',
      'nama_kota': 'JAKARTA PUSAT',
      'nama_provinsi': 'DKI JAKARTA',
      'alamat_lengkap': 'Jl. Rahasia No. 1',
    });
    expect(a.label, 'Gambir, Jakarta Pusat, Dki Jakarta');
    expect(a.label.contains('Rahasia'), isFalse);
  });

  test('kecamatan kosong dilewati; semua kosong = kosong', () {
    expect(
      AsalPengiriman.dariJson({'nama_kota': 'MALANG', 'nama_provinsi': 'JAWA TIMUR'}).label,
      'Malang, Jawa Timur',
    );
    expect(AsalPengiriman.dariJson({}).kosong, isTrue);
  });
}
