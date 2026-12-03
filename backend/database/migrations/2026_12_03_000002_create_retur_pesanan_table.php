<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Pengajuan retur & refund oleh pelanggan. Satu pesanan hanya boleh punya satu retur.
     */
    public function up(): void
    {
        Schema::create('retur_pesanan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pesanan_id')->unique()->constrained('pesanan')->cascadeOnDelete();
            $table->foreignId('pelanggan_id')->nullable()->constrained('pelanggan')->nullOnDelete();
            $table->string('alasan', 40);
            $table->text('keterangan');
            $table->string('nama_bank', 60);
            $table->string('nomor_rekening', 30);
            $table->string('nama_pemilik_rekening', 100);
            $table->string('status', 30)->default('diajukan')->index();
            $table->text('catatan_admin')->nullable();
            $table->unsignedBigInteger('jumlah_refund')->nullable();
            $table->timestamp('diputuskan_pada')->nullable();
            $table->timestamp('barang_diterima_pada')->nullable();
            $table->timestamp('dana_dikembalikan_pada')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('retur_pesanan');
    }
};
