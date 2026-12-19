import 'package:flutter_test/flutter_test.dart';
import 'package:fashion_store/fitur/alamat/domain/pencocok_wilayah.dart';
import 'package:fashion_store/models/lokasi.dart';

DestinasiRajaOngkir _d(
  String id,
  String desa,
  String kec,
  String kota,
  String prov, [
  String pos = '',
]) => DestinasiRajaOngkir(
  id: id,
  label: '$desa, $kec, $kota, $prov',
  namaKota: kota,
  kecamatan: kec,
  kelurahan: desa,
  provinsi: prov,
  kodePos: pos,
);

void main() {
  final kandidat = [
    _d('1', 'LAWANG', 'PRINGGABAYA', 'LOMBOK TIMUR', 'NUSA TENGGARA BARAT'),
    _d('2', 'LAWANG', 'LAWANG', 'MALANG', 'JAWA TIMUR', '65211'),
    _d('3', 'TURIREJO', 'LAWANG', 'MALANG', 'JAWA TIMUR', '65216'),
  ];

  test('Lawang, Malang tidak jatuh ke Lombok', () {
    final h = PencocokWilayah.pilih(
      kandidat,
      kelurahan: 'Lawang',
      kecamatan: 'Lawang',
      kota: 'Kabupaten Malang',
      provinsi: 'Jawa Timur',
      kodePos: '65211',
    );
    expect(h!.destinasi.id, '2');
    expect(h.apakahSekitar, isFalse);
  });

  test('desa tidak ada → pilih desa lain di kecamatan yang sama (sekitar)', () {
    final h = PencocokWilayah.pilih(
      kandidat,
      kelurahan: 'Bedali',
      kecamatan: 'Lawang',
      kota: 'Malang',
      provinsi: 'Jawa Timur',
    );
    expect(h!.destinasi.kecamatan, 'LAWANG');
    expect(h.destinasi.provinsi, 'JAWA TIMUR');
    expect(h.apakahSekitar, isTrue);
  });

  test('provinsi berbeda → tidak ada kecocokan (tanpa tebakan)', () {
    final h = PencocokWilayah.pilih(
      [kandidat.first],
      kelurahan: 'Lawang',
      kecamatan: 'Lawang',
      kota: 'Malang',
      provinsi: 'Jawa Timur',
    );
    expect(h, isNull);
  });

  test('singkatan provinsi DI Yogyakarta', () {
    expect(
      PencocokWilayah.provinsiSama('DI YOGYAKARTA', 'Daerah Istimewa Yogyakarta'),
      isTrue,
    );
    expect(PencocokWilayah.provinsiSama('JAWA TIMUR', 'Jawa Barat'), isFalse);
  });
}
