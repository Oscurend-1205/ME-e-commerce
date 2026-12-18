import 'package:flutter_test/flutter_test.dart';

import 'package:fashion_store/models/chat.dart';

void main() {
  test('PesanChat membaca balasan, tag, dan penanda terhapus', () {
    final p = PesanChat.fromJson({
      'id': 5,
      'percakapan_id': 1,
      'jenis': 'teks',
      'isi': '@Budi lihat ini',
      'milik_saya': true,
      'dihapus': false,
      'balas_id': 3,
      'balasan': {
        'id': 3,
        'jenis': 'gambar',
        'isi': 'Mengirim foto',
        'pengirim_nama': 'Ani',
        'milik_saya': false,
      },
      'tag': [
        {'id': 2, 'nama': 'Budi'},
      ],
    });

    expect(p.balasId, 3);
    expect(p.balasan!.ringkas, 'Foto');
    expect(p.balasan!.pengirimNama, 'Ani');
    expect(p.tag.single.nama, 'Budi');
    expect(p.dihapus, false);

    final hapus = p.tandaiDihapus();
    expect(hapus.dihapus, true);
    expect(hapus.isi, 'Pesan ini telah dihapus');
    expect(hapus.balasan, isNull);
    expect(hapus.tag, isEmpty);
    expect(hapus.id, p.id);
  });

  test('kutipan balasan pesan terhapus tidak membocorkan isi', () {
    const b = BalasanChat(id: 1, jenis: 'teks', isi: 'rahasia', dihapus: true);
    expect(b.ringkas, 'Pesan ini telah dihapus');
  });

  test('StatusChat membaca mengetik, terkirim, dibaca, dan id terhapus', () {
    final s = StatusChat.fromJson({
      'mengetik': [
        {'id': 2, 'nama': 'Budi'},
      ],
      'diterima_semua_id': 9,
      'dibaca_semua_id': 7,
      'dihapus_ids': [4, 6],
    });
    expect(s.mengetik.single.nama, 'Budi');
    expect(s.diterimaSemuaId, 9);
    expect(s.dibacaSemuaId, 7);
    expect(s.dihapusIds, {4, 6});
  });

  test('PercakapanChat membaca latar dan foto grup', () {
    final c = PercakapanChat.fromJson({
      'id': 1,
      'tipe': 'grup',
      'nama': 'Geng',
      'foto': 'https://x.test/f.jpg',
      'latar_url': 'https://x.test/l.jpg',
    });
    expect(c.foto, 'https://x.test/f.jpg');
    expect(c.latarUrl, 'https://x.test/l.jpg');

    final tanpa = PercakapanChat.fromJson({
      'id': 2,
      'tipe': 'grup',
      'nama': 'X',
    });
    expect(tanpa.latarUrl, isNull);
  });
}
