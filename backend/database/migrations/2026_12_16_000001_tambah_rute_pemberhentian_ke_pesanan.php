<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->json('rute_pemberhentian')->nullable()->after('selesai_pada');
            $table->unsignedTinyInteger('indeks_pemberhentian')->default(0)->after('rute_pemberhentian');
        });
    }

    public function down(): void
    {
        Schema::table('pesanan', function (Blueprint $table) {
            $table->dropColumn(['rute_pemberhentian', 'indeks_pemberhentian']);
        });
    }
};
