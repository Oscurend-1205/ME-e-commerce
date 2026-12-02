<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Token login kini disimpan dalam bentuk hash SHA-256 dan punya masa berlaku.
     * Token lama (tersimpan polos) dihapus, sehingga semua pelanggan perlu login ulang.
     */
    public function up(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->timestamp('api_token_kedaluwarsa')->nullable()->after('api_token');
        });

        DB::table('pelanggan')->update(['api_token' => null]);
    }

    public function down(): void
    {
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->dropColumn('api_token_kedaluwarsa');
        });
    }
};
