<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('kode_promo', function (Blueprint $table) {
            $table->id();
            $table->string('kode', 40)->unique();
            $table->string('deskripsi', 255)->nullable();
            $table->string('jenis', 10)->default('persen'); // persen | nominal
            $table->unsignedInteger('nilai');               // persen (1-100) atau rupiah
            $table->unsignedInteger('maks_diskon')->nullable();
            $table->unsignedInteger('min_belanja')->default(0);
            $table->unsignedInteger('kuota')->nullable();   // null = tanpa batas
            $table->unsignedInteger('terpakai')->default(0);
            $table->boolean('aktif')->default(true);
            $table->dateTime('mulai_pada')->nullable();
            $table->dateTime('berakhir_pada')->nullable();
            $table->timestamps();
        });

        Schema::table('pesanan', function (Blueprint $table) {
            $table->string('kode_promo', 40)->nullable()->after('biaya_penanganan');
            $table->unsignedInteger('diskon')->default(0)->after('kode_promo');
        });

        // Kode contoh agar fitur langsung bisa dicoba; admin dapat mengubah atau menghapusnya.
        DB::table('kode_promo')->insert([
            'kode' => 'ASIKINAJA',
            'deskripsi' => 'Diskon 40% untuk produk',
            'jenis' => 'persen',
            'nilai' => 40,
            'aktif' => true,
            'created_at' => now(),
            'updated_at' => now(),
        ]);
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropColumn(['kode_promo', 'diskon']);
        });
        Schema::dropIfExists('kode_promo');
    }
};
