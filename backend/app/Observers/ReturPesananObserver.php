<?php

namespace App\Observers;

use App\Models\ReturPesanan;
use App\Support\NotifikasiPelanggan;

class ReturPesananObserver
{
    public function created(ReturPesanan $retur): void
    {
        NotifikasiPelanggan::kirim($retur->pesanan, 'retur_diajukan', $retur);
    }

    public function updated(ReturPesanan $retur): void
    {
        if ($retur->wasChanged('status')) {
            NotifikasiPelanggan::kirim($retur->pesanan, 'retur_' . $retur->status, $retur);
        }
    }
}
