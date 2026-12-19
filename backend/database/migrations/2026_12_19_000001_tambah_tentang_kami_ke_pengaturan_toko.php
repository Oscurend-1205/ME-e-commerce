<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pengaturan_toko', function (Blueprint $table) {
            $table->longText('tentang_kami_md')->nullable()->after('kurir_aktif');
        });
    }

    public function down(): void
    {
        Schema::table('pengaturan_toko', function (Blueprint $table) {
            $table->dropColumn('tentang_kami_md');
        });
    }
};
