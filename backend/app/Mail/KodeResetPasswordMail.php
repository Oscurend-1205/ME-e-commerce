<?php

namespace App\Mail;

use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class KodeResetPasswordMail extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(
        public string $nama,
        public string $kode,
        public int $masaBerlakuMenit,
    ) {
    }

    public function envelope(): Envelope
    {
        return new Envelope(
            subject: 'Kode Reset Password ' . config('app.name'),
        );
    }

    public function content(): Content
    {
        return new Content(
            view: 'emails.kode-reset-password',
            text: 'emails.kode-reset-password-teks',
        );
    }
}
