<!doctype html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <title>Kode Reset Password</title>
</head>
<body style="margin:0;padding:24px;background:#f5f5f4;font-family:Arial,Helvetica,sans-serif;color:#111827;">
    <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:480px;margin:0 auto;background:#ffffff;padding:32px;">
        <tr>
            <td>
                <p style="font-size:28px;font-weight:700;letter-spacing:6px;margin:0 0 24px;">ME</p>
                <p style="margin:0 0 12px;">Halo {{ $nama }},</p>
                <p style="margin:0 0 20px;line-height:1.5;">
                    Kami menerima permintaan untuk mengatur ulang password akun Anda.
                    Masukkan kode berikut di aplikasi:
                </p>
                <p style="font-size:32px;font-weight:700;letter-spacing:8px;margin:0 0 20px;text-align:center;">{{ $kode }}</p>
                <p style="margin:0 0 12px;line-height:1.5;color:#4b5563;font-size:13px;">
                    Kode berlaku {{ $masaBerlakuMenit }} menit. Jangan berikan kode ini kepada siapa pun,
                    termasuk pihak yang mengaku dari {{ config('app.name') }}.
                </p>
                <p style="margin:0;line-height:1.5;color:#4b5563;font-size:13px;">
                    Jika Anda tidak meminta reset password, abaikan email ini. Password Anda tidak berubah.
                </p>
            </td>
        </tr>
    </table>
</body>
</html>
