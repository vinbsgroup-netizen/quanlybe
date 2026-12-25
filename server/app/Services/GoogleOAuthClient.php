<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Str;
use RuntimeException;

/**
 * Đăng nhập bằng Google qua trình duyệt (OAuth, loại Web), chép từ dự án ntracnghiem.
 * Chỉ xin email: không lấy tên, ảnh hay dữ liệu nào khác của tài khoản Google.
 */
class GoogleOAuthClient
{
    private const AUTHORIZATION_ENDPOINT = 'https://accounts.google.com/o/oauth2/v2/auth';

    private const TOKEN_ENDPOINT = 'https://oauth2.googleapis.com/token';

    private const USERINFO_ENDPOINT = 'https://openidconnect.googleapis.com/v1/userinfo';

    public function configured(): bool
    {
        return filled(config('services.google.client_id')) && filled(config('services.google.client_secret'));
    }

    public function authorizationUrl(string $state): string
    {
        return self::AUTHORIZATION_ENDPOINT.'?'.http_build_query([
            'client_id' => config('services.google.client_id'),
            'redirect_uri' => $this->redirectUri(),
            'response_type' => 'code',
            'scope' => 'openid email',
            'state' => $state,
            'prompt' => 'select_account',
        ], '', '&', PHP_QUERY_RFC3986);
    }

    /**
     * @return array{id: string, email: string, email_verified: bool}
     *
     * @throws RuntimeException với lời giải thích để hiện cho bố mẹ.
     */
    public function userFromAuthorizationCode(string $code): array
    {
        $token = Http::asForm()->timeout(10)->post(self::TOKEN_ENDPOINT, [
            'client_id' => config('services.google.client_id'),
            'client_secret' => config('services.google.client_secret'),
            'code' => $code,
            'grant_type' => 'authorization_code',
            'redirect_uri' => $this->redirectUri(),
        ]);
        if (! $token->successful() || blank($token->json('access_token'))) {
            throw new RuntimeException('Google chưa xác nhận được tài khoản. Thử lại nhé.');
        }

        $profile = Http::withToken((string) $token->json('access_token'))
            ->acceptJson()
            ->timeout(10)
            ->get(self::USERINFO_ENDPOINT);
        if (! $profile->successful() || blank($profile->json('sub')) || blank($profile->json('email'))) {
            throw new RuntimeException('Không đọc được email của tài khoản Google. Thử lại nhé.');
        }

        return [
            'id' => (string) $profile->json('sub'),
            'email' => Str::lower((string) $profile->json('email')),
            'email_verified' => (bool) $profile->json('email_verified', false),
        ];
    }

    private function redirectUri(): string
    {
        return (string) (config('services.google.redirect_uri') ?: route('google.callback'));
    }
}
