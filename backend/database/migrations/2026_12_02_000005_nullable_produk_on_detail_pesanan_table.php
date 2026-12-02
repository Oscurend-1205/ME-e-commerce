<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Sebelumnya FK detail_pesanan -> produk/varian_produk memblokir penghapusan produk
     * yang pernah dibeli (galat 500), bahkan bila pesanannya sudah selesai.
     * detail_pesanan sudah menyalin nama_produk, ukuran, warna, dan harga_satuan,
     * jadi rujukannya cukup dikosongkan (NULL) saat produk dihapus; riwayat tetap utuh.
     * Penghapusan produk pada pesanan AKTIF tetap ditolak 409 oleh ProdukController.
     */
    public function up(): void
    {
        Schema::table('detail_pesanan', function (Blueprint $table) {
            $table->dropForeign(['produk_id']);
            $table->dropForeign(['varian_id']);
        });

        Schema::table('detail_pesanan', function (Blueprint $table) {
            $table->unsignedBigInteger('produk_id')->nullable()->change();
            $table->unsignedBigInteger('varian_id')->nullable()->change();

            $table->foreign('produk_id')->references('id')->on('produk')->nullOnDelete();
            $table->foreign('varian_id')->references('id')->on('varian_produk')->nullOnDelete();
        });
    }

    public function down(): void
    {
        Schema::table('detail_pesanan', function (Blueprint $table) {
            $table->dropForeign(['produk_id']);
            $table->dropForeign(['varian_id']);
        });

        // Catatan: gagal bila sudah ada baris dengan produk_id/varian_id NULL.
        Schema::table('detail_pesanan', function (Blueprint $table) {
            $table->unsignedBigInteger('produk_id')->nullable(false)->change();
            $table->unsignedBigInteger('varian_id')->nullable(false)->change();

            $table->foreign('produk_id')->references('id')->on('produk');
            $table->foreign('varian_id')->references('id')->on('varian_produk');
        });
    }
};
