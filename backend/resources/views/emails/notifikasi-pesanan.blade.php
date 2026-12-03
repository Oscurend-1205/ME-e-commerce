<!doctype html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <title>{{ $judul }}</title>
</head>
<body style="margin:0;padding:24px;background:#f5f5f4;font-family:Arial,Helvetica,sans-serif;color:#111827;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:520px;margin:0 auto;background:#ffffff;padding:32px;">
        <tr>
            <td>
                <p style="font-size:28px;font-weight:700;letter-spacing:6px;margin:0 0 24px;">ME</p>
                <p style="font-size:18px;font-weight:700;margin:0 0 12px;">{{ $judul }}</p>
                <p style="margin:0 0 12px;">Halo {{ $namaPelanggan }},</p>
                <p style="margin:0 0 20px;line-height:1.5;">{{ $isi }}</p>

                <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="font-size:13px;border-top:1px solid #e5e7eb;">
                    <tr>
                        <td style="padding:8px 0;color:#6b7280;">Nomor pesanan</td>
                        <td style="padding:8px 0;text-align:right;font-weight:700;">{{ $pesanan->nomor_pesanan }}</td>
                    </tr>
                    <tr>
                        <td style="padding:8px 0;color:#6b7280;">Total</td>
                        <td style="padding:8px 0;text-align:right;">Rp {{ number_format((int) $pesanan->total, 0, ',', '.') }}</td>
                    </tr>
                    @if ($jenis === 'dikirim' && $pesanan->nomor_resi)
                        <tr>
                            <td style="padding:8px 0;color:#6b7280;">Nomor resi</td>
                            <td style="padding:8px 0;text-align:right;font-weight:700;">{{ $pesanan->nomor_resi }}</td>
                        </tr>
                    @endif
                    @if ($retur)
                        <tr>
                            <td style="padding:8px 0;color:#6b7280;">Status retur</td>
                            <td style="padding:8px 0;text-align:right;">{{ $statusRetur }}</td>
                        </tr>
                        @if ($retur->jumlah_refund)
                            <tr>
                                <td style="padding:8px 0;color:#6b7280;">Jumlah refund</td>
                                <td style="padding:8px 0;text-align:right;font-weight:700;">Rp {{ number_format((int) $retur->jumlah_refund, 0, ',', '.') }}</td>
                            </tr>
                        @endif
                        @if ($retur->catatan_admin)
                            <tr>
                                <td colspan="2" style="padding:8px 0;color:#374151;">Catatan toko: {{ $retur->catatan_admin }}</td>
                            </tr>
                        @endif
                    @endif
                </table>

                @if ($jenis === 'dikirim' && $pesanan->nomor_resi)
                    <p style="margin:20px 0 0;"><a href="{{ $pesanan->urlLacak() }}" style="color:#111827;font-weight:700;">Lacak paket</a></p>
                @endif

                <p style="margin:24px 0 0;line-height:1.5;color:#6b7280;font-size:12px;">
                    Email ini dikirim otomatis. Detail lengkap ada di menu Pesanan pada aplikasi {{ config('app.name') }}.
                </p>
            </td>
        </tr>
    </table>
</body>
</html>
