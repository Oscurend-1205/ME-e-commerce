<?php

namespace App\Http\Controllers;

use OpenApi\Attributes as OA;

#[OA\Info(
    title: 'Toko ME (ME Atelier) REST API',
    version: '1.0.0',
    description: 'Dokumentasi REST API Aplikasi Toko ME (Kelompok 02)'
)]
#[OA\Server(url: '/api', description: 'API Server')]
#[OA\SecurityScheme(
    securityScheme: 'bearerAuth',
    type: 'http',
    scheme: 'bearer',
    description: 'Masukkan api_token yang diperoleh dari POST /api/auth/login'
)]
#[OA\SecurityScheme(
    securityScheme: 'adminKey',
    type: 'apiKey',
    in: 'header',
    name: 'X-Admin-Key',
    description: 'Kunci admin untuk endpoint manajemen katalog produk'
)]
abstract class Controller
{
    //
}
