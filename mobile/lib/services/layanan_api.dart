import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';

import '../constants.dart';
import '../models/api_response.dart';
import '../models/estimasi_checkout.dart';
import 'basis_data_lokal.dart';
import 'cache_foto.dart';
import 'keranjang_offline.dart';
import 'state_pengguna.dart';

class LayananApi {
  /// Instance Dio bersama dengan keep-alive, timeout terpusat, dan interceptor
  /// autentikasi otomatis (Bearer token atau X-Pelanggan-Id tamu).
  static final Dio _dio = _buatDio();

  static Dio get dio => _dio;

  static Dio _buatDio() {
    final instance = Dio(
      BaseOptions(
        connectTimeout: Konstan.batasWaktu,
        receiveTimeout: Konstan.batasWaktu,
        sendTimeout: Konstan.batasWaktu,
        validateStatus: (_) => true,
        headers: const {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    instance.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // `tokenKhusus` dipakai saat logout: token lama harus tetap terkirim
          // walau sesi sudah dikosongkan.
          final token =
              (options.extra['tokenKhusus'] as String?) ??
              StatePengguna.tokenNotifier.value;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            options.headers.remove('X-Pelanggan-Id');
          } else {
            options.headers.remove('Authorization');
            options.headers['X-Pelanggan-Id'] = Konstan.pelangganId.toString();
          }
          handler.next(options);
        },
      ),
    );

    return instance;
  }

  // =====================================================================
  //  AUTENTIKASI
  // =====================================================================

  /// POST /api/auth/register — Daftar akun baru
  static Future<ApiResponse> register({
    required String nama,
    required String email,
    required String password,
    String? noTelp,
  }) async {
    try {
      final body = <String, dynamic>{
        'nama': nama,
        'email': email,
        'password': password,
      };
      if (noTelp != null && noTelp.isNotEmpty) {
        body['no_telp'] = noTelp;
      }

      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/auth/register',
        data: body,
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/auth/login — Masuk dengan email & password
  static Future<ApiResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/auth/login',
        data: {'email': email, 'password': password},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/auth/google — Masuk dengan Google ID Token
  static Future<ApiResponse> loginGoogle({required String idToken}) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/auth/google',
        data: {'id_token': idToken},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/auth/logout — Keluar dari akun
  static Future<ApiResponse> logout() async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/auth/logout',
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// GET /api/auth/me — Ambil data profil yang sedang login (cache offline)
  static Future<ApiResponse> ambilProfil() {
    return _getDenganCache(
      '${Konstan.baseUrl}/auth/me',
      _kunciPribadi('profil'),
    );
  }

  /// PUT /api/auth/profil — Lengkapi nama lengkap & nomor telepon (email tidak diubah)
  static Future<ApiResponse> perbaruiProfil({
    required String nama,
    required String noTelp,
  }) async {
    try {
      final respons = await _dio.put<dynamic>(
        '${Konstan.baseUrl}/auth/profil',
        data: {'nama': nama, 'no_telp': noTelp},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/auth/foto — Unggah foto profil baru (kamera/galeri)
  static Future<ApiResponse> unggahFotoProfil(String filePath) async {
    try {
      final formData = FormData.fromMap({
        'foto': await MultipartFile.fromFile(filePath),
      });
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/auth/foto',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/auth/lupa-password — Minta kode reset 6 digit via email
  static Future<ApiResponse> lupaPassword(String email) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/auth/lupa-password',
        data: {'email': email},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/auth/reset-password — Ganti password memakai kode dari email
  static Future<ApiResponse> resetPassword({
    required String email,
    required String kode,
    required String password,
    required String konfirmasiPassword,
  }) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/auth/reset-password',
        data: {
          'email': email,
          'kode': kode,
          'password': password,
          'password_confirmation': konfirmasiPassword,
        },
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// DELETE /api/auth/akun — Hapus akun sendiri (konfirmasi password)
  static Future<ApiResponse> hapusAkun(String password) async {
    try {
      final respons = await _dio.delete<dynamic>(
        '${Konstan.baseUrl}/auth/akun',
        data: {'password': password},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  // =====================================================================
  //  RETUR & REFUND
  // =====================================================================

  /// POST /api/pesanan/{id}/retur — Ajukan retur pesanan yang sudah selesai
  static Future<ApiResponse> ajukanRetur({
    required int pesananId,
    required String alasan,
    required String keterangan,
    required String namaBank,
    required String nomorRekening,
    required String namaPemilikRekening,
  }) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/pesanan/$pesananId/retur',
        data: {
          'alasan': alasan,
          'keterangan': keterangan,
          'nama_bank': namaBank,
          'nomor_rekening': nomorRekening,
          'nama_pemilik_rekening': namaPemilikRekening,
        },
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  // =====================================================================
  //  PRODUK & BANNER
  // =====================================================================

  /// GET /api/hero-banners — Ambil daftar hero banner beranda
  static Future<ApiResponse> ambilHeroBanner() async {
    final respon = await _getDenganCache(
      '${Konstan.baseUrl}/hero-banners',
      'publik:hero-banners',
    );
    // Simpan semua slide ke cache foto, termasuk yang belum pernah tampil.
    if (respon.berhasil) CacheFoto.unduhDariJson(respon.data);
    return respon;
  }

  /// GET /api/lookbooks — Ambil edisi lookbook majalah
  static Future<ApiResponse> ambilLookbook() async {
    final respon = await _getDenganCache(
      '${Konstan.baseUrl}/lookbooks',
      'publik:lookbooks',
    );
    if (respon.berhasil) CacheFoto.unduhDariJson(respon.data);
    return respon;
  }

  // =====================================================================
  //  FAVORIT (PER AKUN)
  // =====================================================================

  /// POST /api/favorit/sinkron — gabungkan favorit perangkat ke akun; balasan
  /// berisi daftar gabungan `produk_ids`.
  static Future<ApiResponse> sinkronFavorit(List<int> produkIds) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/favorit/sinkron',
        data: {'produk_ids': produkIds},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/favorit/{id} — tambah satu produk ke favorit akun
  static Future<ApiResponse> tambahFavorit(int produkId) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/favorit/$produkId',
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// DELETE /api/favorit/{id} — hapus satu produk dari favorit akun
  static Future<ApiResponse> hapusFavorit(int produkId) async {
    try {
      final respons = await _dio.delete<dynamic>(
        '${Konstan.baseUrl}/favorit/$produkId',
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// GET /api/produk — Ambil daftar produk (opsional: filter kategori, cari)
  static Future<ApiResponse> ambilProduk({
    String? kategori,
    String? cari,
  }) async {
    final params = <String, dynamic>{};
    if (kategori != null && kategori.isNotEmpty) params['kategori'] = kategori;
    if (cari != null && cari.isNotEmpty) params['cari'] = cari;

    final respon = await _getDenganCache(
      '${Konstan.baseUrl}/produk',
      'publik:produk:${kategori ?? ''}|${(cari ?? '').toLowerCase()}',
      queryParameters: params.isNotEmpty ? params : null,
    );

    if (respon.berhasil) {
      if (!respon.dariCache && respon.data is List) {
        // Simpan foto & rincian produk di latar belakang untuk mode offline.
        CacheFoto.unduhDariDataProduk(respon.data);
        if (params.isEmpty) unawaited(_praMuatRincian(respon.data as List));
      }
      return respon;
    }

    // Offline & kategori/pencarian ini belum pernah dibuka: saring dari daftar lengkap tersimpan.
    final offline = respon.code == 'NO_CONNECTION' || respon.code == 'TIMEOUT';
    if (offline && params.isNotEmpty) {
      final semua = await BasisDataLokal.baca('publik:produk:|');
      if (semua is List) {
        final k = (kategori ?? '').trim().toLowerCase();
        final q = (cari ?? '').trim().toLowerCase();
        final hasil = semua.where((p) {
          if (p is! Map) return false;
          if (k.isNotEmpty && '${p['kategori'] ?? ''}'.toLowerCase() != k) {
            return false;
          }
          if (q.isEmpty) return true;
          final teks =
              '${p['nama'] ?? ''} ${p['merek'] ?? ''} ${p['kategori'] ?? ''}'
                  .toLowerCase();
          return teks.contains(q);
        }).toList();
        BasisDataLokal.dataDariCacheNotifier.value = true;
        return ApiResponse(
          status: 'sukses',
          code: '200',
          message: 'Menampilkan data tersimpan (offline).',
          data: hasil,
          dariCache: true,
        );
      }
    }
    return respon;
  }

  /// ID produk yang rinciannya sudah dicoba disimpan pada sesi ini.
  static final Set<int> _rincianSudahDipraMuat = <int>{};
  static bool _sedangPraMuat = false;

  /// Simpan rincian (varian, stok, foto) produk teratas ke cache supaya halaman
  /// rincian & pemilihan varian tetap bisa dibuka saat offline.
  static Future<void> _praMuatRincian(List daftar) async {
    if (_sedangPraMuat) return;
    _sedangPraMuat = true;
    try {
      var jumlah = 0;
      for (final p in daftar) {
        if (jumlah >= 40) break;
        final id = p is Map ? p['id'] : null;
        if (id is! int || !_rincianSudahDipraMuat.add(id)) continue;
        final kunci = 'publik:produk_detail:$id';
        if (await BasisDataLokal.baca(kunci) != null) continue;
        jumlah++;
        final respon = await _getBiasa('${Konstan.baseUrl}/produk/$id');
        if (!respon.berhasil || respon.data == null) {
          _rincianSudahDipraMuat.remove(id);
          if (respon.code == 'NO_CONNECTION' || respon.code == 'TIMEOUT') break;
          continue;
        }
        await BasisDataLokal.simpan(kunci, respon.data);
        CacheFoto.unduhDariDataProduk(respon.data);
      }
    } catch (_) {
      // Pra-muat hanya pelengkap; kegagalan tidak boleh mengganggu aplikasi.
    } finally {
      _sedangPraMuat = false;
    }
  }

  /// GET /api/produk/{id} — Ambil rincian produk (cache offline)
  static Future<ApiResponse> ambilRincianProduk(int id) async {
    final respon = await _getDenganCache(
      '${Konstan.baseUrl}/produk/$id',
      'publik:produk_detail:$id',
    );
    if (respon.berhasil && !respon.dariCache) {
      CacheFoto.unduhDariDataProduk(respon.data);
    }
    return respon;
  }

  /// POST /api/produk — Tambah produk baru
  static Future<ApiResponse> tambahProduk(Map<String, dynamic> data) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/produk',
        data: data,
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// PUT /api/produk/{id} — Ubah produk
  static Future<ApiResponse> ubahProduk(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final respons = await _dio.put<dynamic>(
        '${Konstan.baseUrl}/produk/$id',
        data: data,
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// DELETE /api/produk/{id} — Hapus produk
  static Future<ApiResponse> hapusProduk(int id) async {
    try {
      final respons = await _dio.delete<dynamic>(
        '${Konstan.baseUrl}/produk/$id',
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  // =====================================================================
  //  KERANJANG (OFFLINE-FIRST: CACHE BACA + ANTREAN MUTASI)
  // =====================================================================

  /// GET /api/keranjang — Ambil isi keranjang.
  /// Item yang masih menunggu dikirim (dibuat saat offline) ikut ditampilkan
  /// dengan penanda `tertunda`.
  static Future<ApiResponse> ambilKeranjang() async {
    final respon = await _getDenganCache(
      '${Konstan.baseUrl}/keranjang',
      _kunciPribadi('keranjang'),
    );
    if (!respon.berhasil || respon.data is! Map) return respon;

    final gabungan = await KeranjangOffline.gabungkan(
      Map<String, dynamic>.from(respon.data as Map),
    );
    return ApiResponse(
      status: respon.status,
      code: respon.code,
      message: respon.message,
      data: gabungan,
      dariCache: respon.dariCache,
    );
  }

  /// POST /api/keranjang — Tambahkan item ke keranjang. Bila offline, item
  /// disimpan di antrean lokal (respons `tertunda`) dan dikirim otomatis saat online.
  static Future<ApiResponse> tambahKeKeranjang({
    required int produkId,
    required int varianId,
    required int jumlah,
  }) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/keranjang',
        data: {'produk_id': produkId, 'varian_id': varianId, 'jumlah': jumlah},
      );
      return _prosesRespons(respons);
    } catch (e) {
      final galat = _tanganiGalat(e);
      if (galat.code == 'NO_CONNECTION' || galat.code == 'TIMEOUT') {
        final id = await KeranjangOffline.catatTambah(
          produkId: produkId,
          varianId: varianId,
          jumlah: jumlah,
        );
        if (id != null) {
          return ApiResponse(
            status: 'sukses',
            code: '202',
            message: 'Tertunda, menunggu kembali online.',
            dariCache: true,
          );
        }
      }
      return galat;
    }
  }

  /// PUT /api/keranjang/{id} — Ubah item keranjang (antre otomatis bila offline)
  static Future<ApiResponse> ubahItemKeranjang(
    int id, {
    int? jumlah,
    int? varianId,
  }) {
    // Item tertunda belum ada di server: ubah langsung di antrean lokal.
    if (KeranjangOffline.apakahTertunda(id)) {
      return _ubahItemTertunda(id, jumlah: jumlah, varianId: varianId);
    }

    final body = <String, dynamic>{};
    if (jumlah != null) body['jumlah'] = jumlah;
    if (varianId != null) body['varian_id'] = varianId;

    return _kirimDenganAntrean(
      metode: 'PUT',
      url: '${Konstan.baseUrl}/keranjang/$id',
      body: body,
    );
  }

  /// PUT /api/keranjang/{id} — Ubah jumlah item keranjang
  static Future<ApiResponse> ubahJumlahKeranjang(int id, int jumlah) {
    return ubahItemKeranjang(id, jumlah: jumlah);
  }

  /// DELETE /api/keranjang/{id} — Hapus item dari keranjang (antre otomatis bila offline)
  static Future<ApiResponse> hapusDariKeranjang(int id) async {
    // Item tertunda belum ada di server: cukup batalkan dari antrean lokal.
    if (KeranjangOffline.apakahTertunda(id)) {
      await KeranjangOffline.hapusTertunda(id);
      return ApiResponse(
        status: 'sukses',
        code: '200',
        message: 'Item dihapus dari tas belanja.',
        dariCache: true,
      );
    }
    return _kirimDenganAntrean(
      metode: 'DELETE',
      url: '${Konstan.baseUrl}/keranjang/$id',
    );
  }

  static Future<ApiResponse> _ubahItemTertunda(
    int id, {
    int? jumlah,
    int? varianId,
  }) async {
    if (varianId != null) {
      return ApiResponse(
        status: 'gagal',
        code: '422',
        message:
            'Item tertunda belum bisa diubah variannya. Hapus lalu tambahkan ulang.',
      );
    }
    if (jumlah != null &&
        await KeranjangOffline.ubahJumlahTertunda(id, jumlah)) {
      return ApiResponse(
        status: 'sukses',
        code: '202',
        message: 'Tertunda, menunggu kembali online.',
        dariCache: true,
      );
    }
    return ApiResponse(
      status: 'gagal',
      code: '404',
      message: 'Item tidak ditemukan di tas belanja.',
    );
  }

  // =====================================================================
  //  KURIR
  // =====================================================================

  /// GET /api/kurir — Ambil daftar kurir (cache offline)
  static Future<ApiResponse> ambilKurir() {
    return _getDenganCache('${Konstan.baseUrl}/kurir', 'publik:kurir');
  }

  // =====================================================================
  //  CHECKOUT
  // =====================================================================

  /// POST /api/checkout/estimasi — Ambil ringkasan tagihan hasil hitung server
  static Future<ApiResponse<EstimasiCheckout>> estimasiCheckout({
    required int kurirId,
    required List<int> itemKeranjangIds,
    int? alamatId,
    int? ongkirRajaOngkir,
    String? kodePromo,
  }) async {
    try {
      final body = <String, dynamic>{
        'kurir_id': kurirId,
        'item_keranjang_ids': itemKeranjangIds,
        'alamat_id': ?alamatId,
        'ongkir_rajaongkir': ?ongkirRajaOngkir,
        if (kodePromo != null && kodePromo.isNotEmpty) 'kode_promo': kodePromo,
      };
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/checkout/estimasi',
        data: body,
      );

      final response = _prosesRespons(respons);
      if (!response.berhasil) {
        return ApiResponse<EstimasiCheckout>(
          status: response.status,
          code: response.code,
          message: response.message,
          errors: response.errors,
        );
      }

      if (response.data is! Map<String, dynamic>) {
        return ApiResponse<EstimasiCheckout>(
          status: 'gagal',
          code: '500',
          message: 'Respons estimasi tidak valid dari server.',
        );
      }

      return ApiResponse<EstimasiCheckout>(
        status: response.status,
        code: response.code,
        message: response.message,
        data: EstimasiCheckout.fromJson(response.data as Map<String, dynamic>),
        errors: response.errors,
      );
    } on FormatException {
      return ApiResponse<EstimasiCheckout>(
        status: 'gagal',
        code: '500',
        message: 'Respons estimasi tidak valid dari server.',
      );
    } catch (e) {
      final response = _tanganiGalat(e);
      return ApiResponse<EstimasiCheckout>(
        status: response.status,
        code: response.code,
        message: response.message,
        errors: response.errors,
      );
    }
  }

  // =====================================================================
  //  CHAT: TEMAN (via ID profil), PERCAKAPAN PRIBADI & GRUP
  // =====================================================================

  static Future<ApiResponse> _kirimChat(
    String metode,
    String path, {
    Map<String, dynamic>? data,
    Map<String, dynamic>? query,
  }) async {
    try {
      final respons = await _dio.request<dynamic>(
        '${Konstan.baseUrl}/chat$path',
        data: data,
        queryParameters: query,
        options: Options(method: metode),
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// Daftarkan token FCM perangkat ini ke akun yang sedang login.
  static Future<ApiResponse> daftarPerangkatFcm(String token) =>
      _kirimChat('POST', '/perangkat', data: {'token': token});

  /// Lepas token FCM dari akun (saat logout). [tokenSesi] = token login lama.
  static Future<ApiResponse> lepasPerangkatFcm(
    String token,
    String tokenSesi,
  ) async {
    try {
      final respons = await _dio.request<dynamic>(
        '${Konstan.baseUrl}/chat/perangkat',
        data: {'token': token},
        options: Options(method: 'DELETE', extra: {'tokenKhusus': tokenSesi}),
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  static Future<ApiResponse> ambilProfilChat() => _kirimChat('GET', '/profil');
  static Future<ApiResponse> cariProfilChat(String kode) =>
      _kirimChat('GET', '/cari', query: {'kode': kode});
  static Future<ApiResponse> ambilDaftarTeman() => _kirimChat('GET', '/teman');
  static Future<ApiResponse> kirimPermintaanTeman(String kodeProfil) =>
      _kirimChat('POST', '/teman', data: {'kode_profil': kodeProfil});
  static Future<ApiResponse> ambilPermintaanTeman() =>
      _kirimChat('GET', '/teman/permintaan');
  static Future<ApiResponse> terimaPermintaanTeman(int id) =>
      _kirimChat('POST', '/teman/permintaan/$id/terima');
  static Future<ApiResponse> tolakPermintaanTeman(int id) =>
      _kirimChat('POST', '/teman/permintaan/$id/tolak');
  static Future<ApiResponse> batalPermintaanTeman(int id) =>
      _kirimChat('DELETE', '/teman/permintaan/$id');
  static Future<ApiResponse> hapusTeman(int pelangganId) =>
      _kirimChat('DELETE', '/teman/$pelangganId');

  static Future<ApiResponse> ambilRingkasanChat() =>
      _kirimChat('GET', '/ringkasan');
  static Future<ApiResponse> ambilDaftarPercakapan() =>
      _kirimChat('GET', '/percakapan');
  static Future<ApiResponse> bukaPercakapanPribadi(int temanId) =>
      _kirimChat('POST', '/percakapan/pribadi', data: {'teman_id': temanId});
  static Future<ApiResponse> buatGrupChat(String nama, List<int> anggotaIds) =>
      _kirimChat(
        'POST',
        '/percakapan/grup',
        data: {'nama': nama, 'anggota_ids': anggotaIds},
      );
  static Future<ApiResponse> ambilDetailPercakapan(int id) =>
      _kirimChat('GET', '/percakapan/$id');
  static Future<ApiResponse> ambilPesanChat(
    int id, {
    int? setelahId,
    int? sebelumId,
  }) => _kirimChat(
    'GET',
    '/percakapan/$id/pesan',
    query: {'setelah_id': ?setelahId, 'sebelum_id': ?sebelumId},
  );
  static Future<ApiResponse> kirimPesanChat(
    int id,
    String isi, {
    String jenis = 'teks',
    int? produkId,
    int? balasId,
    List<int> tagIds = const [],
  }) => _kirimChat(
    'POST',
    '/percakapan/$id/pesan',
    data: {
      'jenis': jenis,
      'isi': isi,
      'produk_id': ?produkId,
      'balas_id': ?balasId,
      if (tagIds.isNotEmpty) 'tag_ids': tagIds,
    },
  );

  /// Status percakapan: yang sedang mengetik, terkirim/dibaca, pesan terhapus.
  static Future<ApiResponse> ambilStatusChat(int id) =>
      _kirimChat('GET', '/percakapan/$id/status');

  /// Beri tahu lawan bicara bahwa saya sedang mengetik.
  static Future<ApiResponse> kirimMengetikChat(int id) =>
      _kirimChat('POST', '/percakapan/$id/mengetik');

  static Future<ApiResponse> hapusPesanChat(int id, int pesanId) =>
      _kirimChat('DELETE', '/percakapan/$id/pesan/$pesanId');

  static Future<ApiResponse> jadikanAdminGrup(int id, int anggotaId) =>
      _kirimChat(
        'POST',
        '/percakapan/$id/admin',
        data: {'anggota_id': anggotaId},
      );

  /// Ubah nama/foto/latar grup (admin). Berkas dikirim sebagai multipart.
  static Future<ApiResponse> ubahProfilGrup(
    int id, {
    String? nama,
    List<int>? fotoBytes,
    String? fotoNama,
    List<int>? latarBytes,
    String? latarNama,
    bool hapusFoto = false,
    bool hapusLatar = false,
  }) async {
    try {
      final formData = FormData.fromMap({
        'nama': ?nama,
        if (fotoBytes != null)
          'foto': MultipartFile.fromBytes(
            fotoBytes,
            filename: fotoNama ?? 'foto.jpg',
          ),
        if (latarBytes != null)
          'latar': MultipartFile.fromBytes(
            latarBytes,
            filename: latarNama ?? 'latar.jpg',
          ),
        if (hapusFoto) 'hapus_foto': 1,
        if (hapusLatar) 'hapus_latar': 1,
      });
      final respons = await _dio.post(
        '${Konstan.baseUrl}/chat/percakapan/$id/profil',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  static Future<ApiResponse> kirimLampiranChat(
    int id, {
    required String jenis,
    required List<int> bytes,
    required String filename,
    String? isi,
    int? balasId,
  }) async {
    try {
      final formData = FormData.fromMap({
        'jenis': jenis,
        if (isi != null && isi.trim().isNotEmpty) 'isi': isi.trim(),
        'balas_id': ?balasId,
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final respons = await _dio.post(
        '${Konstan.baseUrl}/chat/percakapan/$id/pesan',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  static Future<ApiResponse> tambahAnggotaGrup(int id, List<int> anggotaIds) =>
      _kirimChat(
        'POST',
        '/percakapan/$id/anggota',
        data: {'anggota_ids': anggotaIds},
      );
  static Future<ApiResponse> keluarGrup(int id) =>
      _kirimChat('POST', '/percakapan/$id/keluar');

  // =====================================================================
  //  BUKU ALAMAT (sumber tunggal untuk halaman Akun & Checkout)
  // =====================================================================

  /// GET /api/alamat
  static Future<ApiResponse> ambilAlamat() async {
    try {
      final respons = await _dio.get<dynamic>('${Konstan.baseUrl}/alamat');
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/alamat
  static Future<ApiResponse> tambahAlamat(Map<String, dynamic> data) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/alamat',
        data: data,
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// PUT /api/alamat/{id}
  static Future<ApiResponse> ubahAlamat(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final respons = await _dio.put<dynamic>(
        '${Konstan.baseUrl}/alamat/$id',
        data: data,
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// PATCH /api/alamat/{id}/utama — mengembalikan daftar alamat terbaru
  static Future<ApiResponse> jadikanAlamatUtama(int id) async {
    try {
      final respons = await _dio.patch<dynamic>(
        '${Konstan.baseUrl}/alamat/$id/utama',
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// DELETE /api/alamat/{id} — mengembalikan daftar alamat terbaru
  static Future<ApiResponse> hapusAlamat(int id) async {
    try {
      final respons = await _dio.delete<dynamic>(
        '${Konstan.baseUrl}/alamat/$id',
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/checkout — Proses checkout dengan Idempotency Key.
  /// Bila [alamatId] diisi, backend memakai nama/telepon/alamat dari buku alamat.
  static Future<ApiResponse> checkout({
    required String nama,
    required String alamat,
    int? alamatId,
    String? telepon,
    String? catatan,
    required int kurirId,
    required int metodePembayaranId,
    required String kunciIdempoten,
    required List<int> itemKeranjangIds,
    int? ongkirRajaOngkir,
    String? kurirLayanan,
    String? kodePromo,
  }) async {
    try {
      final body = {
        'nama': nama,
        'alamat': alamat,
        'alamat_id': ?alamatId,
        if (telepon != null && telepon.isNotEmpty) 'telepon': telepon,
        if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
        'kurir_id': kurirId,
        'metode_pembayaran_id': metodePembayaranId,
        'item_keranjang_ids': itemKeranjangIds,
        'ongkir_rajaongkir': ?ongkirRajaOngkir,
        if (kurirLayanan != null && kurirLayanan.isNotEmpty)
          'kurir_layanan': kurirLayanan,
        if (kodePromo != null && kodePromo.isNotEmpty) 'kode_promo': kodePromo,
      };

      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/checkout',
        data: body,
        options: Options(headers: {'X-Kunci-Idempoten': kunciIdempoten}),
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// GET /api/payment/status/{orderId} — Cek status pembayaran
  static Future<ApiResponse> cekStatusPembayaran(String orderId) {
    return _getBiasa('${Konstan.baseUrl}/payment/status/$orderId');
  }

  // ---------------------------------------------------------------------
  //  ME Pay (dompet saldo). Operasi uang TIDAK memakai antrean offline:
  //  harus berhasil/gagal saat itu juga agar saldo tidak ambigu.
  // ---------------------------------------------------------------------

  /// GET /api/me-pay — saldo, batas top up, bank VA, transaksi terakhir
  static Future<ApiResponse> ambilMePay() {
    return _getBiasa('${Konstan.baseUrl}/me-pay');
  }

  /// GET /api/me-pay/riwayat?page= — riwayat mutasi saldo (terbaru dulu)
  static Future<ApiResponse> ambilRiwayatMePay({int halaman = 1}) {
    return _getBiasa(
      '${Konstan.baseUrl}/me-pay/riwayat',
      queryParameters: {'page': halaman},
    );
  }

  /// POST /api/me-pay/topup — buat tagihan top up (metode: `qris` / `va`)
  static Future<ApiResponse> buatTopUpMePay({
    required int nominal,
    required String metode,
    String? bank,
  }) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/me-pay/topup',
        data: {'nominal': nominal, 'metode': metode, 'bank': ?bank},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// GET /api/me-pay/topup/{referensi} — status top up (server sinkron ke Midtrans)
  static Future<ApiResponse> cekTopUpMePay(String referensi) {
    return _getBiasa('${Konstan.baseUrl}/me-pay/topup/$referensi');
  }

  /// GET /api/payment/status-midtrans — Cek status kesehatan gateway Midtrans
  static Future<ApiResponse> cekStatusMidtrans() {
    return _getBiasa('${Konstan.baseUrl}/payment/status-midtrans');
  }

  /// POST /api/pesanan/{id}/fallback-cod — Alihkan pesanan online yang gagal ke COD
  static Future<ApiResponse> fallbackCod({
    required int pesananId,
    String? alasan,
  }) async {
    try {
      final body = {if (alasan != null && alasan.isNotEmpty) 'alasan': alasan};
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/pesanan/$pesananId/fallback-cod',
        data: body,
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/checkout/promo — Periksa kode promo untuk item terpilih
  static Future<ApiResponse> cekKodePromo({
    required String kode,
    required List<int> itemKeranjangIds,
  }) async {
    try {
      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/checkout/promo',
        data: {'kode_promo': kode, 'item_keranjang_ids': itemKeranjangIds},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// POST /api/checkout/cod — Checkout langsung menggunakan metode COD
  static Future<ApiResponse> checkoutCod({
    required String nama,
    required String alamat,
    String? catatan,
    required int kurirId,
    required String kunciIdempoten,
    required List<int> itemKeranjangIds,
  }) async {
    try {
      final body = {
        'nama': nama,
        'alamat': alamat,
        if (catatan != null && catatan.isNotEmpty) 'catatan': catatan,
        'kurir_id': kurirId,
        'item_keranjang_ids': itemKeranjangIds,
      };

      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/checkout/cod',
        data: body,
        options: Options(headers: {'X-Kunci-Idempoten': kunciIdempoten}),
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  // =====================================================================
  //  ONGKIR (RAJAONGKIR)
  // =====================================================================

  /// POST /api/ongkir — Cek ongkir real-time dari RajaOngkir
  static Future<ApiResponse> cekOngkir({
    String? origin,
    required String destination,
    required int weight,
    String? courier,
    String? namaTujuan,
    double? latitudeTujuan,
    double? longitudeTujuan,
  }) async {
    try {
      final body = <String, dynamic>{
        'destination': destination,
        'weight': weight,
      };
      // Detail alamat tujuan: dipakai backend untuk estimasi jarak bila RajaOngkir tidak tersedia
      if (namaTujuan != null && namaTujuan.trim().isNotEmpty) {
        body['destination_name'] = namaTujuan.trim();
      }
      if (latitudeTujuan != null && longitudeTujuan != null) {
        body['destination_lat'] = latitudeTujuan;
        body['destination_lng'] = longitudeTujuan;
      }
      if (origin != null && origin.isNotEmpty) body['origin'] = origin;
      if (courier != null && courier.isNotEmpty) body['courier'] = courier;

      final respons = await _dio.post<dynamic>(
        '${Konstan.baseUrl}/ongkir',
        data: body,
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// GET /api/pengaturan-toko — Ambil profil toko dan lokasi gudang/origin RajaOngkir
  static Future<ApiResponse> ambilPengaturanToko() {
    return _getDenganCache(
      '${Konstan.baseUrl}/pengaturan-toko',
      'publik:pengaturan-toko',
    );
  }

  /// GET /api/kota — Ambil daftar kota untuk autocomplete
  static Future<ApiResponse> ambilKota({String? search}) {
    return _getBiasa(
      '${Konstan.baseUrl}/kota',
      queryParameters: search != null ? {'search': search} : null,
    );
  }

  /// GET /api/provinsi — Ambil daftar provinsi
  static Future<ApiResponse> ambilProvinsi() {
    return _getDenganCache('${Konstan.baseUrl}/provinsi', 'publik:provinsi');
  }

  /// GET /api/kecamatan — Ambil daftar kecamatan berdasarkan kota
  static Future<ApiResponse> ambilKecamatan(String cityId) {
    return _getBiasa(
      '${Konstan.baseUrl}/kecamatan',
      queryParameters: {'city_id': cityId},
    );
  }

  // =====================================================================
  //  PESANAN
  // =====================================================================

  /// GET /api/pesanan — Ambil riwayat pesanan (cache offline)
  static Future<ApiResponse> ambilRiwayatPesanan() {
    return _getDenganCache(
      '${Konstan.baseUrl}/pesanan',
      _kunciPribadi('pesanan'),
    );
  }

  /// GET /api/pesanan/{id} — Ambil rincian pesanan (cache offline)
  static Future<ApiResponse> ambilRincianPesanan(int id) {
    return _getDenganCache(
      '${Konstan.baseUrl}/pesanan/$id',
      _kunciPribadi('pesanan:$id'),
    );
  }

  /// PATCH /api/pesanan/{id}/status — Ubah status pesanan
  static Future<ApiResponse> ubahStatusPesanan(int id, String status) async {
    try {
      final respons = await _dio.patch<dynamic>(
        '${Konstan.baseUrl}/pesanan/$id/status',
        data: {'status': status},
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  // =====================================================================
  //  METODE PEMBAYARAN
  // =====================================================================

  /// GET /api/metode-pembayaran — Ambil daftar metode pembayaran (cache offline)
  static Future<ApiResponse> ambilMetodePembayaran() {
    return _getDenganCache(
      '${Konstan.baseUrl}/metode-pembayaran',
      'publik:metode-pembayaran',
    );
  }

  // =====================================================================
  //  SINKRONISASI ANTREAN OFFLINE
  // =====================================================================

  /// Kirim ulang semua mutasi yang tertunda di SQLite saat perangkat kembali online.
  /// Mengembalikan jumlah mutasi yang berhasil disinkronkan.
  static Future<int> sinkronkanAntrean() async {
    final antrean = await BasisDataLokal.ambilAntrean();
    var tersinkron = 0;

    for (final item in antrean) {
      final id = item['id'] as int?;
      final metode = (item['metode'] ?? 'POST').toString();
      final url = (item['url'] ?? '').toString();
      if (id == null || url.isEmpty) continue;

      final bodyStr = item['body'] as String?;
      final headersStr = item['headers'] as String?;
      final Object? data = bodyStr == null ? null : jsonDecode(bodyStr);
      final Map<String, dynamic>? headers = headersStr == null
          ? null
          : Map<String, dynamic>.from(jsonDecode(headersStr) as Map);

      try {
        final respons = await _dio.request<dynamic>(
          url,
          data: data,
          options: Options(method: metode, headers: headers),
        );
        final kode = respons.statusCode ?? 0;
        // Server bermasalah/menolak sementara: biarkan di antrean, coba lagi nanti.
        if (kode >= 500 || kode == 401 || kode == 408 || kode == 429) break;
        await BasisDataLokal.hapusAntrean(id);
        await KeranjangOffline.selesaiSinkron(id);
        if (kode < 300) tersinkron++;
      } catch (e) {
        final galat = _tanganiGalat(e);
        if (galat.code == 'NO_CONNECTION' || galat.code == 'TIMEOUT') {
          break;
        }
        // Kesalahan non-jaringan (mis. format invalid) tetap dihapus agar tidak macet.
        await BasisDataLokal.hapusAntrean(id);
        await KeranjangOffline.selesaiSinkron(id);
      }
    }

    if (tersinkron > 0) {
      // Perbarui tas dari server (ID item tertunda diganti ID server) dan katalog.
      await StatePengguna.sinkronkanKeranjang();
      StatePengguna.versiKeranjangNotifier.value++;
      StatePengguna.triggerRefreshKatalog();
    }
    return tersinkron;
  }

  // =====================================================================
  //  HELPER PRIVAT
  // =====================================================================

  /// GET dengan cache SQLite: respons sukses disimpan; bila server tidak
  /// terjangkau (tanpa koneksi / timeout) data terakhir dipakai sebagai
  /// pengganti dan ditandai `dariCache`. Galat dari server (4xx/5xx)
  /// tidak diganti cache agar kesalahan nyata tetap terlihat.
  static Future<ApiResponse> _getDenganCache(
    String url,
    String kunci, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final respon = await _getBiasa(url, queryParameters: queryParameters);
    if (respon.berhasil) {
      BasisDataLokal.dataDariCacheNotifier.value = false;
      if (respon.data != null) {
        unawaited(BasisDataLokal.simpan(kunci, respon.data));
      }
      return respon;
    }
    if (respon.code == 'NO_CONNECTION' || respon.code == 'TIMEOUT') {
      final tersimpan = await BasisDataLokal.baca(kunci);
      if (tersimpan != null) {
        BasisDataLokal.dataDariCacheNotifier.value = true;
        return ApiResponse(
          status: 'sukses',
          code: '200',
          message: 'Menampilkan data tersimpan (offline).',
          data: tersimpan,
          dariCache: true,
        );
      }
    }
    return respon;
  }

  static Future<ApiResponse> _getBiasa(
    String url, {
    Map<String, dynamic>? queryParameters,
  }) async {
    try {
      final respons = await _dio.get<dynamic>(
        url,
        queryParameters: queryParameters,
      );
      return _prosesRespons(respons);
    } catch (e) {
      return _tanganiGalat(e);
    }
  }

  /// Kirim mutasi (POST/PUT/DELETE); bila gagal karena offline/timeout,
  /// simpan ke antrean SQLite untuk disinkronkan saat koneksi kembali.
  static Future<ApiResponse> _kirimDenganAntrean({
    required String metode,
    required String url,
    Map<String, dynamic>? body,
  }) async {
    try {
      final respons = await _dio.request<dynamic>(
        url,
        data: body,
        options: Options(method: metode),
      );
      return _prosesRespons(respons);
    } catch (e) {
      final galat = _tanganiGalat(e);
      if (galat.code == 'NO_CONNECTION' || galat.code == 'TIMEOUT') {
        await BasisDataLokal.tambahAntrean(
          metode: metode,
          url: url,
          body: body,
        );
        // Tampilan tas offline langsung mencerminkan ubah jumlah / hapus item.
        final cocok = RegExp(r'/keranjang/(\d+)$').firstMatch(url);
        if (cocok != null) {
          await KeranjangOffline.terapkanPerubahanServerKeCache(
            metode: metode,
            idItem: int.parse(cocok.group(1)!),
            body: body,
          );
        }
        return ApiResponse(
          status: 'sukses',
          code: '202',
          message: 'Tertunda, menunggu kembali online.',
          dariCache: true,
        );
      }
      return galat;
    }
  }

  /// Kunci cache data pribadi dipisah per pelanggan.
  static String _kunciPribadi(String nama) =>
      'pribadi:${StatePengguna.pelangganIdNotifier.value ?? 'tamu'}:$nama';

  /// Hapus cache data pribadi & antrean — dipanggil saat logout.
  static Future<void> hapusCachePribadi() async {
    await BasisDataLokal.hapusDenganAwalan('pribadi:');
    await BasisDataLokal.kosongkanAntrean();
  }

  /// Memproses Dio Response menjadi ApiResponse
  static ApiResponse _prosesRespons(Response<dynamic> respons) {
    try {
      final raw = respons.data;
      final Map<String, dynamic> json;
      if (raw is Map<String, dynamic>) {
        json = raw;
      } else if (raw is Map) {
        json = Map<String, dynamic>.from(raw);
      } else if (raw is String && raw.isNotEmpty) {
        json = jsonDecode(raw) as Map<String, dynamic>;
      } else {
        throw const FormatException('Body bukan JSON object');
      }
      return ApiResponse.fromJson(json, null);
    } catch (_) {
      return ApiResponse(
        status: 'gagal',
        code: (respons.statusCode ?? 500).toString(),
        message: 'Respons tidak valid dari server.',
      );
    }
  }

  /// Menangani exception jaringan / timeout Dio & lainnya
  static ApiResponse _tanganiGalat(Object e) {
    if (e is DioException) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        return ApiResponse(
          status: 'gagal',
          code: 'TIMEOUT',
          message: 'Server tidak merespons. Silakan coba lagi.',
        );
      }
      if (e.type == DioExceptionType.connectionError ||
          e.error is SocketException) {
        return ApiResponse(
          status: 'gagal',
          code: 'NO_CONNECTION',
          message:
              'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        );
      }
    }

    if (e is SocketException) {
      return ApiResponse(
        status: 'gagal',
        code: 'NO_CONNECTION',
        message:
            'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      );
    }

    if (e is TimeoutException) {
      return ApiResponse(
        status: 'gagal',
        code: 'TIMEOUT',
        message: 'Server tidak merespons. Silakan coba lagi.',
      );
    }

    return ApiResponse(
      status: 'gagal',
      code: '500',
      message: 'Terjadi kesalahan. Silakan coba lagi.',
    );
  }
}
