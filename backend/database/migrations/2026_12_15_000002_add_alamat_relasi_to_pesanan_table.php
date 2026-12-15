<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            // Snapshot data penerima saat checkout (tetap utuh meski alamat di buku alamat diubah/dihapus)
            $table->string('telepon_penerima', 30)->nullable()->after('nama_penerima');
            $table->foreignId('alamat_pelanggan_id')->nullable()->after('telepon_penerima')
                ->constrained('alamat_pelanggan')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropConstrainedForeignId('alamat_pelanggan_id');
            $table->dropColumn('telepon_penerima');
        });
    }
};
