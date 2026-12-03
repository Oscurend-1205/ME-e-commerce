{{ $judul }}

Halo {{ $namaPelanggan }},

{{ $isi }}

Nomor pesanan: {{ $pesanan->nomor_pesanan }}
Total: Rp {{ number_format((int) $pesanan->total, 0, ',', '.') }}
@if ($jenis === 'dikirim' && $pesanan->nomor_resi)
Nomor resi: {{ $pesanan->nomor_resi }}
Lacak paket: {{ $pesanan->urlLacak() }}
@endif
@if ($retur)
Status retur: {{ $statusRetur }}
@if ($retur->jumlah_refund)
Jumlah refund: Rp {{ number_format((int) $retur->jumlah_refund, 0, ',', '.') }}
@endif
@if ($retur->catatan_admin)
Catatan toko: {{ $retur->catatan_admin }}
@endif
@endif

Email ini dikirim otomatis oleh {{ config('app.name') }}.
