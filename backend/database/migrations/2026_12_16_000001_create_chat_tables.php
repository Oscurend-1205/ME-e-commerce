<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Str;

return new class extends Migration
{
    public function up(): void
    {
        // ID profil publik untuk tambah teman (tidak membocorkan ID database berurutan)
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->string('kode_profil', 12)->nullable()->unique()->after('id');
        });

        DB::table('pelanggan')->whereNull('kode_profil')->orderBy('id')->each(function ($row) {
            do {
                $kode = 'ME' . strtoupper(Str::random(6));
            } while (DB::table('pelanggan')->where('kode_profil', $kode)->exists());
            DB::table('pelanggan')->where('id', $row->id)->update(['kode_profil' => $kode]);
        });

        Schema::create('pertemanan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pengirim_id')->constrained('pelanggan')->cascadeOnDelete();
            $table->foreignId('penerima_id')->constrained('pelanggan')->cascadeOnDelete();
            // menunggu | diterima | ditolak
            $table->string('status', 20)->default('menunggu');
            $table->timestamp('diterima_pada')->nullable();
            $table->timestamps();

            $table->unique(['pengirim_id', 'penerima_id']);
            $table->index(['penerima_id', 'status']);
        });

        Schema::create('percakapan', function (Blueprint $table) {
            $table->id();
            // pribadi | grup
            $table->string('tipe', 10);
            $table->string('nama')->nullable();
            // Kunci unik obrolan pribadi: "idKecil-idBesar"
            $table->string('kunci_pribadi', 50)->nullable()->unique();
            $table->foreignId('dibuat_oleh')->nullable()->constrained('pelanggan')->nullOnDelete();
            $table->timestamp('pesan_terakhir_pada')->nullable();
            $table->timestamps();
        });

        Schema::create('anggota_percakapan', function (Blueprint $table) {
            $table->id();
            $table->foreignId('percakapan_id')->constrained('percakapan')->cascadeOnDelete();
            $table->foreignId('pelanggan_id')->constrained('pelanggan')->cascadeOnDelete();
            // admin | anggota
            $table->string('peran', 10)->default('anggota');
            $table->unsignedBigInteger('terakhir_dibaca_id')->default(0);
            $table->timestamps();

            $table->unique(['percakapan_id', 'pelanggan_id']);
            $table->index('pelanggan_id');
        });

        Schema::create('pesan_chat', function (Blueprint $table) {
            $table->id();
            $table->foreignId('percakapan_id')->constrained('percakapan')->cascadeOnDelete();
            $table->foreignId('pengirim_id')->nullable()->constrained('pelanggan')->nullOnDelete();
            // teks | sistem (mis. "Budi menambahkan Ani")
            $table->string('jenis', 10)->default('teks');
            $table->text('isi');
            $table->timestamps();

            $table->index(['percakapan_id', 'id']);
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('pesan_chat');
        Schema::dropIfExists('anggota_percakapan');
        Schema::dropIfExists('percakapan');
        Schema::dropIfExists('pertemanan');
        Schema::table('pelanggan', function (Blueprint $table) {
            $table->dropUnique(['kode_profil']);
            $table->dropColumn('kode_profil');
        });
    }
};
