import 'package:material_ui/material_ui.dart';

import '../../../theme.dart';
import '../domain/penyedia_foto.dart';
import 'lembar_foto_profil.dart';

/// Menampilkan lembar edit profil. [onSimpan] dipanggil setelah lembar ditutup.
void tampilkanEditProfil(
  BuildContext context, {
  required String namaAwal,
  required String emailAwal,
  required void Function(SumberFoto sumber) onPilihSumber,
  required void Function(String nama, String email) onSimpan,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: TemaAplikasi.surfaceWhite,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => _LembarEditProfil(
      namaAwal: namaAwal,
      emailAwal: emailAwal,
      onPilihSumber: onPilihSumber,
      onSimpan: onSimpan,
    ),
  );
}

/// Pemilik controller teks (dibuang bersama lembar; tanpa setState).
class _LembarEditProfil extends StatefulWidget {
  final String namaAwal;
  final String emailAwal;
  final void Function(SumberFoto sumber) onPilihSumber;
  final void Function(String nama, String email) onSimpan;

  const _LembarEditProfil({
    required this.namaAwal,
    required this.emailAwal,
    required this.onPilihSumber,
    required this.onSimpan,
  });

  @override
  State<_LembarEditProfil> createState() => _LembarEditProfilState();
}

class _LembarEditProfilState extends State<_LembarEditProfil> {
  late final TextEditingController _nama = TextEditingController(
    text: widget.namaAwal,
  );
  late final TextEditingController _email = TextEditingController(
    text: widget.emailAwal,
  );

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    super.dispose();
  }

  static const _dekorasi = InputDecoration(
    isDense: true,
    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    border: OutlineInputBorder(
      borderSide: BorderSide(color: TemaAplikasi.borderGray),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(color: TemaAplikasi.primary),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ItemSumberFoto.kamera(
            onTap: () {
              Navigator.pop(context);
              widget.onPilihSumber(SumberFoto.kamera);
            },
          ),
          ItemSumberFoto.galeri(
            onTap: () {
              Navigator.pop(context);
              widget.onPilihSumber(SumberFoto.galeri);
            },
          ),
          const Divider(height: 16),
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: TemaAplikasi.borderGray,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'EDIT PROFIL ME ATELIER',
                style: TextStyle(
                  fontSize: 13,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w700,
                  color: TemaAplikasi.primary,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'NAMA LENGKAP',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: TemaAplikasi.secondary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _nama,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            decoration: _dekorasi.copyWith(hintText: 'Nama lengkap Anda'),
          ),
          const SizedBox(height: 14),
          const Text(
            'ALAMAT EMAIL',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              color: TemaAplikasi.secondary,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(fontSize: 13),
            decoration: _dekorasi.copyWith(hintText: 'nama@domain.com'),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: TemaAplikasi.borderGray),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  child: const Text(
                    'BATAL',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w600,
                      color: TemaAplikasi.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final nama = _nama.text;
                    final email = _email.text;
                    Navigator.pop(context);
                    widget.onSimpan(nama, email);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: TemaAplikasi.primary,
                    foregroundColor: TemaAplikasi.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'SIMPAN',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
