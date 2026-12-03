<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Waktu pesanan berstatus "selesai" — dasar perhitungan batas pengajuan retur.
     * Pesanan lama yang sudah selesai diisi dari updated_at sebagai perkiraan terbaik.
     */
    public function up(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->timestamp('selesai_pada')->nullable()->after('dikirim_pada');
        });

        DB::table('pesanan')
            ->where('status', 'selesai')
            ->whereNull('selesai_pada')
            ->update(['selesai_pada' => DB::raw('updated_at')]);
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropColumn('selesai_pada');
        });
    }
};
