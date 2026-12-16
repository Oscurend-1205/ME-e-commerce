<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('lookbooks', function (Blueprint $table) {
            $table->id();
            $table->string('edisi', 80)->default('EDISI 01 // 2026');
            $table->string('judul', 180);
            $table->string('subjudul', 255)->nullable();
            $table->text('kutipan')->nullable();
            $table->text('cerita')->nullable();
            $table->string('gambar_utama')->nullable();
            $table->json('galeri')->nullable();
            $table->unsignedInteger('urutan')->default(1);
            $table->boolean('aktif')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('lookbooks');
    }
};
