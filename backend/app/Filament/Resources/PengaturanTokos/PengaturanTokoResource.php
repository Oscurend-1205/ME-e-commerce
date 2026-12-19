<?php

namespace App\Filament\Resources\PengaturanTokos;

use App\Filament\Resources\PengaturanTokos\Pages\EditPengaturanToko;
use App\Filament\Resources\PengaturanTokos\Pages\ListPengaturanTokos;
use App\Models\PengaturanToko;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\MarkdownEditor;
use Filament\Forms\Components\Select;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Components\Utilities\Set;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Table;
use App\Services\RajaOngkirService;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Support\Facades\Cache;

class PengaturanTokoResource extends Resource
{
    protected static ?string $model = PengaturanToko::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBuildingStorefront;

    protected static string|\UnitEnum|null $navigationGroup = 'Pengaturan';

    protected static ?int $navigationSort = 1;

    protected static ?string $modelLabel = 'Pengaturan Toko';

    protected static ?string $pluralModelLabel = 'Pengaturan Toko';

    protected static ?string $recordTitleAttribute = 'nama_toko';

    public static function canCreate(): bool
    {
        return PengaturanToko::count() === 0;
    }

    public static function canDelete(Model $record): bool
    {
        return false;
    }

    public static function form(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('Identitas Toko')
                    ->description('Informasi brand dan kontak toko ME Atelier')
                    ->schema([
                        TextInput::make('nama_toko')
                            ->label('Nama Toko')
                            ->required()
                            ->maxLength(255),
                        TextInput::make('telepon')
                            ->label('Nomor Telepon / WhatsApp')
                            ->tel()
                            ->maxLength(50),
                        TextInput::make('email')
                            ->label('Alamat Email Toko')
                            ->email()
                            ->maxLength(255),
                    ])
                    ->columns(3),

                Section::make('Lokasi Gudang & Asal Pengiriman (RajaOngkir Origin)')
                    ->description('Lokasi awal keberangkatan paket saat menghitung tarif ongkos kirim real-time. Bawaan: Gambir, Jakarta Pusat.')
                    ->schema([
                        Select::make('cari_lokasi')
                            ->label('Cari Kelurahan / Kecamatan / Kota Asal')
                            ->placeholder('Ketik minimal 3 huruf, mis. "gambir" atau "kebayoran"')
                            ->helperText('Pilih dari hasil RajaOngkir untuk mengisi ID kota, nama kota, provinsi, dan kode pos otomatis.')
                            ->searchable()
                            ->dehydrated(false)
                            ->getSearchResultsUsing(fn (string $search): array => static::cariDestinasi($search))
                            ->getOptionLabelUsing(fn ($value): ?string => Cache::get("rajaongkir_destinasi_{$value}")['label'] ?? null)
                            ->live()
                            ->afterStateUpdated(function ($state, Set $set): void {
                                $data = $state ? Cache::get("rajaongkir_destinasi_{$state}") : null;
                                if (!$data) {
                                    return;
                                }
                                $set('kota_id', (string) $data['id']);
                                $set('nama_kota', $data['city_name'] ?? '');
                                $set('nama_kecamatan', $data['district_name'] ?? '');
                                $set('nama_provinsi', $data['province_name'] ?? '');
                                $set('kode_pos', $data['zip_code'] ?? '');
                            })
                            ->columnSpanFull(),
                        TextInput::make('alamat_lengkap')
                            ->label('Alamat Lengkap Toko / Gudang')
                            ->maxLength(500)
                            ->columnSpanFull(),
                        TextInput::make('kota_id')
                            ->label('ID Kota RajaOngkir (Origin ID)')
                            ->required()
                            ->maxLength(10)
                            ->helperText('Terisi otomatis dari pencarian di atas. Bawaan: 17601 (Gambir, Jakarta Pusat).'),
                        TextInput::make('nama_kecamatan')
                            ->label('Nama Kecamatan')
                            ->maxLength(255)
                            ->helperText('Terisi otomatis dari pencarian di atas. Ditampilkan ke pelanggan sebagai asal pengiriman (bersama kota & provinsi; alamat lengkap tidak ditampilkan).'),
                        TextInput::make('nama_kota')
                            ->label('Nama Kota / Kabupaten')
                            ->required()
                            ->maxLength(255)
                            ->helperText('Contoh: JAKARTA PUSAT'),
                        TextInput::make('provinsi_id')
                            ->label('ID Provinsi RajaOngkir')
                            ->maxLength(10)
                            ->helperText('Opsional (tidak dipakai RajaOngkir Komerce V1).'),
                        TextInput::make('nama_provinsi')
                            ->label('Nama Provinsi')
                            ->maxLength(255)
                            ->helperText('Contoh: DKI JAKARTA'),
                        TextInput::make('kode_pos')
                            ->label('Kode Pos Toko / Gudang')
                            ->maxLength(10),
                    ])
                    ->columns(2),

                Section::make('Biaya Penanganan')
                    ->description('Biaya tetap per pesanan yang ditambahkan ke total tagihan pelanggan saat checkout')
                    ->schema([
                        TextInput::make('biaya_penanganan')
                            ->label('Biaya Penanganan')
                            ->required()
                            ->numeric()
                            ->prefix('Rp')
                            ->minValue(0)
                            ->default(5000)
                            ->helperText('Isi 0 untuk meniadakan. Perubahan hanya berlaku untuk pesanan baru.'),
                    ]),

                Section::make('Integrasi Ekspedisi / Kurir')
                    ->description('Kurir resmi yang digunakan toko untuk kalkulasi ongkos kirim ke pelanggan')
                    ->schema([
                        TextInput::make('kurir_aktif')
                            ->label('Daftar Kurir Aktif')
                            ->required()
                            ->maxLength(255)
                            ->helperText('Pisahkan dengan koma tanpa spasi. Kurir standar RajaOngkir: jne,sicepat,jnt,pos,tiki,wahana')
                            ->columnSpanFull(),
                    ]),

                Section::make('Tentang Kami (Markdown)')
                    ->description('Konten halaman Tentang Kami di bagian paling bawah Beranda aplikasi mobile (mendukung format Markdown .md)')
                    ->schema([
                        MarkdownEditor::make('tentang_kami_md')
                            ->label('Konten Tentang Kami (.md)')
                            ->default(fn (): string => PengaturanToko::tentangKamiDefaultMd())
                            ->helperText('Mendukung heading (#, ##, ###), tebal (**teks**), miring (*teks*), daftar (- item), dan tautan.')
                            ->columnSpanFull(),
                    ]),
            ]);
    }

    /**
     * Cari destinasi RajaOngkir untuk pilihan origin toko. Detail hasil disimpan
     * sementara di cache agar bisa dipakai saat opsi dipilih.
     *
     * @return array<string, string>
     */
    public static function cariDestinasi(string $search): array
    {
        if (mb_strlen(trim($search)) < 3) {
            return [];
        }

        $hasil = (new RajaOngkirService())->getKota($search);
        $opsi = [];
        foreach (($hasil['data'] ?? []) as $item) {
            if (!isset($item['id'])) {
                continue;
            }
            Cache::put("rajaongkir_destinasi_{$item['id']}", $item, now()->addHour());
            $opsi[(string) $item['id']] = (string) ($item['label'] ?? $item['id']);
        }

        return $opsi;
    }

    public static function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('nama_toko')
            ->columns([
                TextColumn::make('nama_toko')
                    ->label('Nama Toko')
                    ->weight('bold')
                    ->searchable(),
                TextColumn::make('nama_kota')
                    ->label('Kota Asal (Origin RajaOngkir)')
                    ->badge()
                    ->color('primary')
                    ->searchable(),
                TextColumn::make('kota_id')
                    ->label('ID Kota')
                    ->badge(),
                TextColumn::make('telepon')
                    ->label('Telepon / WA'),
                TextColumn::make('kurir_aktif')
                    ->label('Kurir Aktif')
                    ->badge()
                    ->color('success'),
                TextColumn::make('updated_at')
                    ->label('Terakhir Diperbarui')
                    ->dateTime()
                    ->sortable(),
            ])
            ->recordActions([
                EditAction::make()
                    ->label('Ubah Lokasi & Toko'),
            ])
            ->toolbarActions([]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListPengaturanTokos::route('/'),
            'edit' => EditPengaturanToko::route('/{record}/edit'),
        ];
    }
}

