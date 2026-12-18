<?php

namespace App\Exceptions;

use RuntimeException;

/**
 * Galat bisnis ME Pay yang pesannya aman ditampilkan ke pengguna
 * (nominal di luar batas, layanan top up bermasalah, dst.).
 */
class MePayException extends RuntimeException
{
    public function __construct(string $message, private int $statusHttp = 422)
    {
        parent::__construct($message);
    }

    public function statusHttp(): int
    {
        return $this->statusHttp;
    }
}
