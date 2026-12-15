<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Toko yang belum pernah diatur admin (masih bernilai bawaan lama: Sleman)
     * dipindahkan ke bawaan baru: Jakarta Pusat. Toko yang sudah diatur tidak disentuh.
     */
    public function up(): void
    {
        DB::table('pengaturan_toko')
            ->where('kota_id', '501')
            ->where('alamat_lengkap', 'Jl. Kaliurang KM 5 No. 42, Sleman')
            ->update([
                'alamat_lengkap' => 'Jl. Medan Merdeka Barat No. 1, Gambir',
                'kota_id' => '17601',
                'nama_kota' => 'JAKARTA PUSAT',
                'provinsi_id' => null,
                'nama_provinsi' => 'DKI JAKARTA',
                'kode_pos' => '10110',
                'updated_at' => now(),
            ]);
    }

    public function down(): void
    {
        // Tidak dikembalikan: data pengaturan toko adalah milik admin.
    }
};
