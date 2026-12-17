<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pesan_chat', function (Blueprint $table) {
            $table->foreignId('balas_id')->nullable()->after('produk_id')
                ->constrained('pesan_chat')->nullOnDelete();
            // [{id, nama}] pengguna yang di-tag (@) dalam pesan
            $table->json('tag')->nullable()->after('balas_id');
            $table->timestamp('dihapus_pada')->nullable()->after('tag');
        });

        Schema::table('percakapan', function (Blueprint $table) {
            $table->string('foto')->nullable()->after('nama');
            $table->string('latar')->nullable()->after('foto');
        });

        Schema::table('anggota_percakapan', function (Blueprint $table) {
            $table->unsignedBigInteger('terakhir_diterima_id')->default(0)->after('terakhir_dibaca_id');
        });
    }

    public function down(): void
    {
        Schema::table('anggota_percakapan', function (Blueprint $table) {
            $table->dropColumn('terakhir_diterima_id');
        });
        Schema::table('percakapan', function (Blueprint $table) {
            $table->dropColumn(['foto', 'latar']);
        });
        Schema::table('pesan_chat', function (Blueprint $table) {
            $table->dropConstrainedForeignId('balas_id');
            $table->dropColumn(['tag', 'dihapus_pada']);
        });
    }
};
