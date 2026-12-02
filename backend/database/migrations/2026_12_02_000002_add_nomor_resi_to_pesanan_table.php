<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Nomor resi diisi admin saat menyerahkan paket ke kurir (aksi "Kirim ke Kurir").
     */
    public function up(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->string('nomor_resi', 50)->nullable()->after('snap_token');
            $table->timestamp('dikirim_pada')->nullable()->after('nomor_resi');
        });
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropColumn(['nomor_resi', 'dikirim_pada']);
        });
    }
};
