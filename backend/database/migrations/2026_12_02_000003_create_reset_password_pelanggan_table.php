<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Kode OTP 6 digit untuk lupa password pelanggan. Kode disimpan dalam bentuk hash,
     * berlaku 15 menit, dan hangus setelah 5 kali salah.
     */
    public function up(): void
    {
        Schema::create('reset_password_pelanggan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pelanggan_id')->unique()->constrained('pelanggan')->cascadeOnDelete();
            $table->string('kode_hash');
            $table->timestamp('kedaluwarsa');
            $table->unsignedTinyInteger('percobaan')->default(0);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reset_password_pelanggan');
    }
};
