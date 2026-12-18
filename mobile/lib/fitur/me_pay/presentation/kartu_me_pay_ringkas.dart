import 'package:material_ui/material_ui.dart';

import '../../../services/state_pengguna.dart';
import '../../../widgets/format_rupiah.dart';
import '../../auth/presentation/halaman_login.dart';
import '../data/me_pay_repository_impl.dart';
import '../domain/me_pay_repository.dart';
import '../domain/sinyal_me_pay.dart';
import '../domain/usecases/muat_dompet.dart';
import '../domain/usecases/muat_riwayat.dart';
import 'halaman_me_pay.dart';
import 'halaman_topup_me_pay.dart';
import 'me_pay_controller.dart';

/// Ringkasan saldo ME Pay di dalam kontainer "Hak Istimewa" halaman profil.
/// Ketuk kartu untuk membuka ME Pay; tombol "Top Up" langsung ke layar top up.
class KartuMePayRingkas extends StatefulWidget {
  /// Dapat diganti (mis. di tes); bawaannya memakai API sungguhan.
  final MePayRepository repositori;

  const KartuMePayRingkas({
    super.key,
    this.repositori = const MePayRepositoryImpl(),
  });

  @override
  State<KartuMePayRingkas> createState() => _KartuMePayRingkasState();
}

class _KartuMePayRingkasState extends State<KartuMePayRingkas> {
  late final MePayController _c = MePayController(
    muatDompet: MuatDompet(widget.repositori),
    muatRiwayat: MuatRiwayat(widget.repositori),
  );

  @override
  void initState() {
    super.initState();
    if (StatePengguna.isLoggedInNotifier.value) _c.muatSaldo();
    StatePengguna.isLoggedInNotifier.addListener(_saatMasukKeluar);
    SinyalMePay.saldoBerubah.addListener(_saatSaldoBerubah);
  }

  @override
  void dispose() {
    StatePengguna.isLoggedInNotifier.removeListener(_saatMasukKeluar);
    SinyalMePay.saldoBerubah.removeListener(_saatSaldoBerubah);
    _c.dispose();
    super.dispose();
  }

  void _saatMasukKeluar() {
    if (!mounted) return;
    if (StatePengguna.isLoggedInNotifier.value) {
      _c.muatSaldo();
    } else {
      // Saldo milik akun sebelumnya tidak boleh tersisa di layar.
      _c.kosongkan();
    }
  }

  void _saatSaldoBerubah() {
    if (mounted && StatePengguna.isLoggedInNotifier.value) {
      _c.muatSaldo(senyap: true);
    }
  }

  Future<void> _buka() async {
    if (!StatePengguna.isLoggedInNotifier.value) {
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const HalamanLogin()),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HalamanMePay(repositori: widget.repositori),
      ),
    );
    if (mounted && StatePengguna.isLoggedInNotifier.value) {
      _c.muatSaldo(senyap: true);
    }
  }

  Future<void> _topUp() async {
    final dompet = _c.dompet;
    if (dompet == null) {
      await _buka();
      return;
    }
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            HalamanTopUpMePay(dompet: dompet, repositori: widget.repositori),
      ),
    );
    if (mounted) _c.muatSaldo(senyap: true);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: StatePengguna.isLoggedInNotifier,
      builder: (context, masuk, _) => ListenableBuilder(
        listenable: _c,
        builder: (context, _) => _bangun(masuk),
      ),
    );
  }

  Widget _bangun(bool masuk) {
    final String saldoTeks;
    final String? keterangan;
    final bool bisaTopUp;

    if (!masuk) {
      saldoTeks = 'Masuk untuk memakai ME Pay';
      keterangan = null;
      bisaTopUp = false;
    } else if (_c.dompet != null) {
      saldoTeks = formatRupiah(_c.dompet!.saldo);
      keterangan = 'Saldo ME Pay';
      bisaTopUp = true;
    } else if (_c.galat) {
      saldoTeks = 'Saldo tidak dapat dimuat';
      keterangan = 'Ketuk untuk membuka ME Pay';
      bisaTopUp = false;
    } else {
      saldoTeks = 'Memuat saldo…';
      keterangan = 'Saldo ME Pay';
      bisaTopUp = false;
    }

    return Material(
      color: const Color(0x1FFFFFFF),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('kartu_me_pay'),
        borderRadius: BorderRadius.circular(16),
        onTap: _buka,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0x33FFFFFF)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                size: 22,
                color: Color(0xFFE9E3DF),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ME Pay',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.5,
                        color: Color(0xFFE9E3DF),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      saldoTeks,
                      key: const Key('saldo_kartu_me_pay'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: masuk && _c.dompet != null ? 18 : 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    if (keterangan != null)
                      Text(
                        keterangan,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xB3FFFFFF),
                        ),
                      ),
                  ],
                ),
              ),
              if (bisaTopUp)
                TextButton(
                  key: const Key('tombol_topup_kartu'),
                  onPressed: _topUp,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFF1D1B1A),
                    backgroundColor: Colors.white,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    minimumSize: const Size(0, 36),
                  ),
                  child: const Text(
                    'Top Up',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xB3FFFFFF),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
