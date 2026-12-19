<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pengaturan_toko', function (Blueprint $table) {
            $table->string('nama_kecamatan')->nullable()->after('nama_kota');
        });

        // Origin bawaan (Gambir, Jakarta Pusat) sudah diketahui kecamatannya.
        DB::table('pengaturan_toko')
            ->where('kota_id', '17601')
            ->whereNull('nama_kecamatan')
            ->update(['nama_kecamatan' => 'GAMBIR']);
    }

    public function down(): void
    {
        Schema::table('pengaturan_toko', function (Blueprint $table) {
            $table->dropColumn('nama_kecamatan');
        });
    }
};
