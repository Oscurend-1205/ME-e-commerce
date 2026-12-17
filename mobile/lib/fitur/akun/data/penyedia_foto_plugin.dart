import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../domain/penyedia_foto.dart';

/// Implementasi [PenyediaFoto] memakai `permission_handler` + `image_picker`.
class PenyediaFotoPlugin implements PenyediaFoto {
  const PenyediaFotoPlugin();

  @override
  Future<StatusIzinFoto> pastikanIzin(SumberFoto sumber) async {
    if (sumber == SumberFoto.kamera) {
      var status = await Permission.camera.status;
      if (!status.isGranted) {
        status = await Permission.camera.request();
      }
      if (status.isGranted) return StatusIzinFoto.diberikan;
      return status.isPermanentlyDenied
          ? StatusIzinFoto.ditolakPermanen
          : StatusIzinFoto.ditolak;
    }

    var status = await Permission.photos.status;
    if (!status.isGranted && !status.isLimited) {
      status = await Permission.photos.request();
    }
    if (status.isGranted || status.isLimited) return StatusIzinFoto.diberikan;

    final storage = await Permission.storage.request();
    if (storage.isGranted) return StatusIzinFoto.diberikan;
    return status.isPermanentlyDenied
        ? StatusIzinFoto.ditolakPermanen
        : StatusIzinFoto.ditolak;
  }

  @override
  Future<String?> pilihFoto(SumberFoto sumber) async {
    final picked = await ImagePicker().pickImage(
      source: sumber == SumberFoto.kamera
          ? ImageSource.camera
          : ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1024,
    );
    return picked?.path;
  }

  @override
  Future<void> bukaPengaturan() async {
    await openAppSettings();
  }
}
