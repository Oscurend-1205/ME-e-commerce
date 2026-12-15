<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Str;

class Pelanggan extends Model
{
    use HasFactory;

    protected $table = 'pelanggan';

    protected $fillable = [
        'kode_profil',
        'nama',
        'email',
        'password',
        'no_telp',
        'foto',
        'api_token',
        'api_token_kedaluwarsa',
        'dihapus_pada',
    ];

    protected $hidden = [
        'password',
        'api_token',
    ];

    protected function casts(): array
    {
        return [
            'password' => 'hashed',
            'api_token_kedaluwarsa' => 'datetime',
            'dihapus_pada' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::creating(function (Pelanggan $pelanggan): void {
            if (empty($pelanggan->kode_profil)) {
                $pelanggan->kode_profil = static::buatKodeProfilUnik();
            }
        });
    }

    /** ID profil publik untuk tambah teman, mis. "ME7K2Q9X". */
    public static function buatKodeProfilUnik(): string
    {
        do {
            $kode = 'ME' . strtoupper(Str::random(6));
        } while (static::where('kode_profil', $kode)->exists());

        return $kode;
    }

    /** Ringkasan publik untuk fitur chat/teman (tanpa email & telepon). */
    public function profilPublik(): array
    {
        return [
            'id' => $this->id,
            'kode_profil' => $this->kode_profil,
            'nama' => $this->nama,
            'foto' => $this->foto,
        ];
    }

    public function sudahDihapus(): bool
    {
        return $this->dihapus_pada !== null;
    }

    /**
     * Hash token sebelum disimpan/dicari, sehingga kebocoran database
     * tidak langsung membocorkan token yang bisa dipakai login.
     */
    public static function hashToken(string $tokenPolos): string
    {
        return hash('sha256', $tokenPolos);
    }

    /**
     * Buat token login baru, simpan hash + masa berlakunya, lalu kembalikan token polos
     * (hanya dikirim sekali ke klien).
     */
    public function buatTokenBaru(): string
    {
        $tokenPolos = Str::random(64);
        $this->api_token = self::hashToken($tokenPolos);
        $this->api_token_kedaluwarsa = now()->addDays(max(1, (int) config('keamanan.masa_berlaku_token_hari', 30)));
        $this->save();

        return $tokenPolos;
    }

    public function cabutToken(): void
    {
        $this->api_token = null;
        $this->api_token_kedaluwarsa = null;
        $this->save();
    }

    public function tokenKedaluwarsa(): bool
    {
        return $this->api_token_kedaluwarsa === null || $this->api_token_kedaluwarsa->isPast();
    }

    public function keranjang()
    {
        return $this->hasMany(Keranjang::class, 'pelanggan_id');
    }

    public function pesanan()
    {
        return $this->hasMany(Pesanan::class, 'pelanggan_id');
    }

    public function alamat()
    {
        return $this->hasMany(AlamatPelanggan::class, 'pelanggan_id');
    }
}
