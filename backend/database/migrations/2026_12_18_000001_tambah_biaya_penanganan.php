<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Biaya penanganan: tarif per pesanan yang diatur admin (bawaan Rp 5.000)
     * dan disalin ke tiap pesanan agar riwayat tidak berubah bila tarif diganti.
     */
    public function up(): void
    {
        Schema::table('pengaturan_toko', function (Blueprint $table) {
            $table->unsignedInteger('biaya_penanganan')->default(5000);
        });

        Schema::table('pesanan', function (Blueprint $table) {
            $table->unsignedInteger('biaya_penanganan')->default(0)->after('ongkir');
        });
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropColumn('biaya_penanganan');
        });

        Schema::table('pengaturan_toko', function (Blueprint $table) {
            $table->dropColumn('biaya_penanganan');
        });
    }
};
