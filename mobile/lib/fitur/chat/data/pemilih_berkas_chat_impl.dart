import 'dart:io' show File;

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/hasil.dart';
import '../domain/pemilih_berkas_chat.dart';

/// Pemilih berkas memakai plugin `image_picker` dan `file_picker`.
class PemilihBerkasChatImpl implements PemilihBerkasChat {
  const PemilihBerkasChatImpl();

  @override
  Future<BerkasChat?> pilihFoto(SumberFoto sumber) async {
    final xfile = await ImagePicker().pickImage(
      source: sumber == SumberFoto.kamera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1400,
    );
    if (xfile == null) return null;
    return BerkasChat(nama: xfile.name, bytes: await xfile.readAsBytes());
  }

  @override
  Future<Hasil<BerkasChat>?> pilihDokumen() async {
    final hasil = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: [
        'pdf',
        'doc',
        'docx',
        'xls',
        'xlsx',
        'ppt',
        'pptx',
        'txt',
        'zip',
        'rar',
        'csv',
      ],
    );
    if (hasil.isEmpty) return null;
    final file = hasil.first;
    final bytes = file.path != null
        ? await File(file.path!).readAsBytes()
        : null;
    if (bytes == null) return const Gagal('File tidak dapat dibaca.');
    return Sukses(BerkasChat(nama: file.name, bytes: bytes));
  }

  @override
  Future<BerkasChat?> pilihGambarGrup({required bool latar}) async {
    final xfile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: latar ? 1600 : 800,
    );
    if (xfile == null) return null;
    return BerkasChat(nama: xfile.name, bytes: await xfile.readAsBytes());
  }
}
