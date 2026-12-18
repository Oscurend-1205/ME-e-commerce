<?php

namespace App\Filament\Resources\HeroBanners;

use App\Support\Media;
use App\Filament\Resources\HeroBanners\Pages\CreateHeroBanner;
use App\Filament\Resources\HeroBanners\Pages\EditHeroBanner;
use App\Filament\Resources\HeroBanners\Pages\ListHeroBanners;
use App\Models\HeroBanner;
use BackedEnum;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\BaseFileUpload;
use Filament\Forms\Components\FileUpload;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Components\Section;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Table;

class HeroBannerResource extends Resource
{
    /** Rasio hero di aplikasi mobile (AspectRatio 3/4). */
    private const RASIO_HERO = '3:4';

    protected static ?string $model = HeroBanner::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedSparkles;

    protected static string|\UnitEnum|null $navigationGroup = 'Tampilan';

    protected static ?int $navigationSort = 1;

    protected static ?string $modelLabel = 'Hero Banner';

    protected static ?string $pluralModelLabel = 'Hero Banner';

    protected static ?string $recordTitleAttribute = 'judul';

    public static function form(Schema $schema): Schema
    {
        return $schema
            ->components([
                Section::make('Foto Banner')
                    ->description('Unggah dan atur foto untuk slider Hero Banner beranda aplikasi. Hero tampil dengan rasio 3:4 (potret); klik ikon pensil pada foto untuk memotong, memutar, atau membalik sesuai tampilan yang diinginkan.')
                    ->schema([
                        FileUpload::make('gambar')
                            ->label('Foto Utama')
                            ->image()
                            ->disk(Media::disk())
                            ->fetchFileInformation(false)
                            ->directory('produk')
                            ->visibility('public')
                            ->imagePreviewHeight('260')
                            ->acceptedFileTypes(['image/jpeg', 'image/png', 'image/webp'])
                            ->maxSize(8192)
                            ->imageEditor()
                            ->imageEditorAspectRatioOptions([self::RASIO_HERO, '4:5', '1:1', null])
                            ->imageCropAspectRatio(self::RASIO_HERO)
                            ->imageResizeMode('cover')
                            ->imageResizeTargetWidth('1080')
                            ->imageResizeTargetHeight('1440')
                            ->helperText('Format JPG/PNG/WebP, maks. 8 MB. Foto otomatis dipotong ke rasio 3:4 (1080×1440 px) agar pas di hero aplikasi; ubah area potong lewat ikon pensil.')
                            ->afterStateHydrated(function (FileUpload $component, ?string $state): void {
                                $component->state(filled($state) ? 'produk/'.basename($state) : null);
                            })
                            ->dehydrateStateUsing(fn (?string $state): ?string => filled($state) ? basename($state) : null)
                            ->getUploadedFileUsing(function (BaseFileUpload $component, string $file, string|array|null $storedFileNames): ?array {
                                $uploaded = $component->getUploadedFile($file, $storedFileNames);

                                if ($uploaded !== null) {
                                    $uploaded['url'] = Media::gambar($file);
                                }

                                return $uploaded;
                            })
                            ->required()
                            ->columnSpanFull(),
                        FileUpload::make('gambar_tambahan')
                            ->label('Foto Tambahan')
                            ->multiple()
                            ->reorderable()
                            ->image()
                            ->disk(Media::disk())
                            ->fetchFileInformation(false)
                            ->directory('produk')
                            ->visibility('public')
                            ->imagePreviewHeight('180')
                            ->acceptedFileTypes(['image/jpeg', 'image/png', 'image/webp'])
                            ->maxSize(8192)
                            ->maxFiles(8)
                            ->imageEditor()
                            ->imageEditorAspectRatioOptions([self::RASIO_HERO, '4:5', '1:1', null])
                            ->imageCropAspectRatio(self::RASIO_HERO)
                            ->imageResizeMode('cover')
                            ->imageResizeTargetWidth('1080')
                            ->imageResizeTargetHeight('1440')
                            ->helperText('Maks. 8 foto tambahan. Semua foto banner bergeser horizontal otomatis di aplikasi; seret untuk mengubah urutan.')
                            ->afterStateHydrated(function (FileUpload $component, array|string|null $state): void {
                                $files = is_array($state) ? $state : (filled($state) ? [$state] : []);
                                $component->state(array_map(
                                    fn (string $file): string => 'produk/'.basename($file),
                                    $files,
                                ));
                            })
                            ->dehydrateStateUsing(fn (?array $state): array => array_values(array_map(
                                fn (string $file): string => basename($file),
                                $state ?? [],
                            )))
                            ->getUploadedFileUsing(function (BaseFileUpload $component, string $file, string|array|null $storedFileNames): ?array {
                                $uploaded = $component->getUploadedFile($file, $storedFileNames);

                                if ($uploaded !== null) {
                                    $uploaded['url'] = Media::gambar($file);
                                }

                                return $uploaded;
                            })
                            ->columnSpanFull(),
                    ]),

                Section::make('Teks & Pengaturan Banner')
                    ->description('Pengaturan teks editorial overlay di atas foto banner.')
                    ->schema([
                        TextInput::make('judul')
                            ->label('Judul Utama')
                            ->default('ME MINIMALISM')
                            ->placeholder('ME MINIMALISM')
                            ->required()
                            ->maxLength(255),
                        TextInput::make('tag')
                            ->label('Label Tag Atas')
                            ->default('BARU TIBA // DROP 01')
                            ->placeholder('BARU TIBA // DROP 01')
                            ->maxLength(100),
                        TextInput::make('koleksi')
                            ->label('Label Koleksi')
                            ->default('ATELIER ÉDITION 2026')
                            ->placeholder('ATELIER ÉDITION 2026')
                            ->maxLength(100),
                        TextInput::make('urutan')
                            ->label('Urutan Slide')
                            ->numeric()
                            ->default(1)
                            ->required(),
                        TextInput::make('subjudul')
                            ->label('Deskripsi / Subjudul')
                            ->default('Eksplorasi siluet bersih, material linen premium, dan palet monokrom abadi.')
                            ->placeholder('Tulis deskripsi singkat...')
                            ->maxLength(500)
                            ->columnSpanFull(),
                        Toggle::make('aktif')
                            ->label('Tampilkan di Banner Beranda')
                            ->default(true),
                    ])
                    ->columns(2),
            ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('judul')
            ->defaultSort('urutan')
            ->reorderable('urutan')
            ->columns([
                ImageColumn::make('gambar_url')
                    ->label('Pratinjau')
                    ->height(80)
                    ->width(60)
                    ->extraImgAttributes(['class' => 'object-cover rounded']),
                TextColumn::make('judul')
                    ->label('Judul')
                    ->searchable()
                    ->sortable(),
                TextColumn::make('tag')
                    ->label('Tag')
                    ->badge()
                    ->color('gray'),
                TextColumn::make('koleksi')
                    ->label('Koleksi')
                    ->toggleable(),
                TextColumn::make('urutan')
                    ->label('Urutan')
                    ->sortable(),
                TextColumn::make('jumlah_slide')
                    ->label('Jumlah Foto')
                    ->state(fn (HeroBanner $record): int => collect([$record->gambar, ...($record->gambar_tambahan ?? [])])
                        ->filter(fn (?string $f): bool => filled($f))
                        ->unique()
                        ->count())
                    ->suffix(' foto'),
                ToggleColumn::make('aktif')
                    ->label('Tampil di Beranda'),
                TextColumn::make('updated_at')
                    ->label('Diperbarui')
                    ->dateTime()
                    ->sortable()
                    ->toggleable(isToggledHiddenByDefault: true),
            ])
            ->recordActions([
                EditAction::make()->label('Ubah'),
                DeleteAction::make()->label('Hapus'),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ListHeroBanners::route('/'),
            'create' => CreateHeroBanner::route('/create'),
            'edit' => EditHeroBanner::route('/{record}/edit'),
        ];
    }
}
