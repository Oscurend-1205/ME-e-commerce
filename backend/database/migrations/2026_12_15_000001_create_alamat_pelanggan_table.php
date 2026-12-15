<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('alamat_pelanggan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pelanggan_id')->constrained('pelanggan')->cascadeOnDelete();
            $table->string('label', 50)->default('Rumah');
            $table->string('nama_penerima');
            $table->string('telepon', 30);
            $table->text('alamat');
            $table->string('catatan', 500)->nullable();
            // ID destinasi RajaOngkir (Komerce V1) untuk hitung ongkir
            $table->string('kota_id', 20)->nullable();
            $table->string('kota_nama')->nullable();
            $table->string('provinsi_nama')->nullable();
            $table->string('kode_pos', 10)->nullable();
            $table->decimal('latitude', 10, 7)->nullable();
            $table->decimal('longitude', 10, 7)->nullable();
            $table->boolean('utama')->default(false);
            $table->timestamps();

            $table->index(['pelanggan_id', 'utama']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('alamat_pelanggan');
    }
};
