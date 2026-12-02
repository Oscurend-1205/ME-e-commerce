<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Penanda akun yang dihapus pemiliknya. Data pribadi dianonimkan, baris tetap ada
     * agar riwayat pesanan (bukti transaksi) tidak rusak.
     */
    public function up(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->timestamp('dihapus_pada')->nullable()->after('api_token_kedaluwarsa');
        });
    }

    public function down(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->dropColumn('dihapus_pada');
        });
    }
};
