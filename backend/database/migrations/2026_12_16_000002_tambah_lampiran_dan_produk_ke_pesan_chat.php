<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pesan_chat', function (Blueprint $table) {
            $table->string('lampiran')->nullable()->after('isi');
            $table->string('nama_lampiran')->nullable()->after('lampiran');
            $table->unsignedInteger('ukuran_lampiran')->nullable()->after('nama_lampiran');
            $table->foreignId('produk_id')->nullable()->after('ukuran_lampiran')
                ->constrained('produk')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('pesan_chat', function (Blueprint $table) {
            $table->dropConstrainedForeignId('produk_id');
            $table->dropColumn(['lampiran', 'nama_lampiran', 'ukuran_lampiran']);
        });
    }
};
