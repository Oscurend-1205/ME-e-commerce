import 'package:fashion_store/constants.dart';
import 'package:fashion_store/models/chat.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('foto profil relatif dari backend diubah menjadi URL lengkap', () {
    final host = Konstan.baseUrl.replaceAll(RegExp(r'/api$'), '');
    expect(
      Konstan.urlAbsolut('/storage/profil/a.jpg'),
      '$host/storage/profil/a.jpg',
    );
    expect(
      Konstan.urlAbsolut('storage/profil/a.jpg'),
      '$host/storage/profil/a.jpg',
    );
    expect(
      Konstan.urlAbsolut('https://cdn.contoh.id/a.jpg'),
      'https://cdn.contoh.id/a.jpg',
    );
    expect(Konstan.urlAbsolut(''), '');
  });

  test('model chat membaca respons API', () {
    final p = PercakapanChat.fromJson({
      'id': 3,
      'tipe': 'grup',
      'nama': 'Geng ME',
      'jumlah_anggota': 3,
      'peran_saya': 'admin',
      'belum_dibaca': 2,
      'pesan_terakhir': {
        'isi': 'Halo',
        'pengirim_nama': 'Budi',
        'milik_saya': false,
      },
      'anggota': [
        {'id': 1, 'kode_profil': 'MEAAAAAA', 'nama': 'Ani', 'peran': 'admin'},
      ],
    });
    expect(p.grup, isTrue);
    expect(p.sayaAdmin, isTrue);
    expect(p.belumDibaca, 2);
    expect(p.pesanTerakhir, 'Halo');
    expect(p.anggota.single.peran, 'admin');
  });
}
