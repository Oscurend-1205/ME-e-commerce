<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('alamat_pelanggan', function (Blueprint $table) {
            // kota_nama = kabupaten/kota, provinsi_nama = provinsi (sudah ada).
            $table->string('desa')->nullable()->after('kota_nama');
            $table->string('kecamatan')->nullable()->after('desa');
        });
    }

    public function down(): void
    {
        Schema::table('alamat_pelanggan', function (Blueprint $table) {
            $table->dropColumn(['desa', 'kecamatan']);
        });
    }
};
