<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        // Satu dompet per pelanggan. Saldo dalam rupiah (bilangan bulat).
        Schema::create('dompet_me_pay', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pelanggan_id')->unique()->constrained('pelanggan')->cascadeOnDelete();
            $table->unsignedBigInteger('saldo')->default(0);
            $table->timestamps();
        });

        // Buku besar: setiap perubahan saldo (dan top up yang masih menunggu) tercatat di sini.
        // `referensi` unik => satu pembayaran / refund / top up tidak mungkin diproses dua kali.
        Schema::create('transaksi_me_pay', function (Blueprint $table) {
            $table->id();
            $table->foreignId('pelanggan_id')->constrained('pelanggan')->cascadeOnDelete();
            $table->foreignId('pesanan_id')->nullable()->constrained('pesanan')->nullOnDelete();
            $table->string('jenis', 20);          // topup | pembayaran | refund
            $table->string('arah', 10);           // masuk | keluar
            $table->string('status', 20);         // menunggu | berhasil | gagal | kedaluwarsa
            $table->unsignedBigInteger('nominal');
            $table->unsignedBigInteger('saldo_sesudah')->nullable();
            $table->string('referensi', 64)->unique();
            $table->string('metode', 30)->nullable();   // qris | va_bca | va_bni | va_bri
            $table->string('keterangan')->nullable();
            $table->json('payload')->nullable();         // data QR / nomor VA dari Midtrans
            $table->timestamp('kedaluwarsa_pada')->nullable();
            $table->timestamps();

            $table->index(['pelanggan_id', 'created_at']);
            $table->index(['pelanggan_id', 'jenis', 'status']);
        });

        // Metode pembayaran baru untuk checkout.
        DB::table('metode_pembayaran')->updateOrInsert(
            ['kode' => 'me_pay'],
            ['nama' => 'ME Pay (Saldo Dompet)', 'created_at' => now(), 'updated_at' => now()],
        );
    }

    public function down(): void
    {
        DB::table('metode_pembayaran')->where('kode', 'me_pay')->delete();
        Schema::dropIfExists('transaksi_me_pay');
        Schema::dropIfExists('dompet_me_pay');
    }
};
