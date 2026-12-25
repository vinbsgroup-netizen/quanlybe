<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Http;
use Tests\TestCase;

class GoogleLoginTest extends TestCase
{
    use RefreshDatabase;

    private const VERIFIER = 'chuoi-bi-mat-cua-ung-dung-dai-hon-bon-muoi-ba-ky-tu';

    protected function setUp(): void
    {
        parent::setUp();
        config([
            'services.google.client_id' => 'client-id.apps.googleusercontent.com',
            'services.google.client_secret' => 'bi-mat',
            'services.google.redirect_uri' => null,
        ]);
    }

    private function challenge(string $verifier = self::VERIFIER): string
    {
        return rtrim(strtr(base64_encode(hash('sha256', $verifier, true)), '+/', '-_'), '=');
    }

    private function fakeGoogle(string $email = 'bo.me@gmail.com', bool $verified = true, string $sub = 'google-123'): void
    {
        Http::fake([
            'oauth2.googleapis.com/token' => Http::response(['access_token' => 'ma-truy-cap']),
            'openidconnect.googleapis.com/v1/userinfo' => Http::response([
                'sub' => $sub, 'email' => $email, 'email_verified' => $verified,
            ]),
        ]);
    }

    /** Mở trang Google, rồi giả như Google trả về; trả lại đường dẫn quay về ứng dụng. */
    private function signInAtGoogle(): string
    {
        $google = $this->get('/auth/google?challenge='.$this->challenge())->assertRedirect()->headers->get('Location');
        $this->assertStringStartsWith('https://accounts.google.com/o/oauth2/v2/auth?', $google);
        parse_str(parse_url($google, PHP_URL_QUERY), $query);
        $this->assertSame('openid email', $query['scope']);
        $this->assertSame(url('/auth/google/callback'), $query['redirect_uri']);

        return $this->get('/auth/google/callback?'.http_build_query(['state' => $query['state'], 'code' => 'ma-google']))
            ->assertRedirect()->headers->get('Location');
    }

    private function appQuery(string $location): array
    {
        $this->assertStringStartsWith('com.vinbs.quanlybe://google?', $location);
        parse_str(parse_url($location, PHP_URL_QUERY), $query);

        return $query;
    }

    public function test_ung_dung_biet_may_chu_da_bat_dang_nhap_google_chua(): void
    {
        $this->getJson('/api/auth-options')->assertExactJson(['google' => true]);
        config(['services.google.client_secret' => null]);
        $this->getJson('/api/auth-options')->assertExactJson(['google' => false]);
    }

    public function test_tao_tai_khoan_moi_bang_google_khong_mat_khau(): void
    {
        $this->fakeGoogle(email: 'Bo.Me@Gmail.com');
        $code = $this->appQuery($this->signInAtGoogle())['code'];

        $this->postJson('/api/google-login', ['code' => $code, 'verifier' => self::VERIFIER])
            ->assertOk()
            ->assertJsonPath('email', 'bo.me@gmail.com')
            ->assertJsonPath('password', false)
            ->assertJsonStructure(['token']);
        $user = User::sole();
        $this->assertSame('google-123', $user->google_id);
        $this->assertFalse($user->hasPassword());

        // Mã chỉ dùng được một lần.
        $this->postJson('/api/google-login', ['code' => $code, 'verifier' => self::VERIFIER])->assertStatus(422);
    }

    public function test_email_da_dang_ky_thi_vao_dung_tai_khoan_cu(): void
    {
        $user = User::create(['email' => 'bo.me@gmail.com', 'password' => 'mat-khau-cu-1']);
        $this->fakeGoogle();
        $code = $this->appQuery($this->signInAtGoogle())['code'];

        $this->postJson('/api/google-login', ['code' => $code, 'verifier' => self::VERIFIER])
            ->assertOk()
            ->assertJsonPath('password', true);
        $this->assertSame(1, User::count());
        $this->assertSame('google-123', $user->fresh()->google_id);
        // Mật khẩu cũ vẫn dùng được.
        $this->postJson('/api/login', ['email' => 'bo.me@gmail.com', 'password' => 'mat-khau-cu-1'])->assertOk();
    }

    public function test_ung_dung_khac_bat_duoc_ma_cung_khong_dung_duoc(): void
    {
        $this->fakeGoogle();
        $code = $this->appQuery($this->signInAtGoogle())['code'];

        $this->postJson('/api/google-login', ['code' => $code, 'verifier' => 'doan-mo-khac'])
            ->assertStatus(422)
            ->assertJsonPath('message', 'Đăng nhập bằng Google chưa xong. Thử lại nhé.');
        $this->assertSame(0, User::first()->tokens()->count());
    }

    public function test_bao_loi_ve_ung_dung(): void
    {
        // Bấm huỷ ở trang Google.
        $state = $this->get('/auth/google?challenge='.$this->challenge())->headers->get('Location');
        parse_str(parse_url($state, PHP_URL_QUERY), $query);
        $back = $this->get('/auth/google/callback?error=access_denied&state='.$query['state'])->headers->get('Location');
        $this->assertSame('Chưa đăng nhập bằng Google.', $this->appQuery($back)['error']);

        // Trạng thái lạ hoặc đã dùng.
        $back = $this->get('/auth/google/callback?code=x&state=khong-co')->headers->get('Location');
        $this->assertSame('Phiên đăng nhập Google đã hết hạn. Thử lại nhé.', $this->appQuery($back)['error']);

        // Email Google chưa xác minh.
        $this->fakeGoogle(verified: false);
        $this->assertSame('Email của tài khoản Google này chưa được xác minh.', $this->appQuery($this->signInAtGoogle())['error']);
        $this->assertSame(0, User::count());

        // Máy chủ chưa có khoá Google.
        config(['services.google.client_id' => null]);
        $back = $this->get('/auth/google?challenge='.$this->challenge())->headers->get('Location');
        $this->assertSame('Máy chủ chưa bật đăng nhập bằng Google.', $this->appQuery($back)['error']);
    }

    public function test_tai_khoan_google_dang_nhap_bang_mat_khau_thi_duoc_huong_dan(): void
    {
        User::create(['email' => 'bo.me@gmail.com', 'google_id' => 'google-123']);

        $this->postJson('/api/login', ['email' => 'bo.me@gmail.com', 'password' => 'gi-cung-duoc'])
            ->assertStatus(422)
            ->assertJsonPath('message', fn (string $message) => str_contains($message, 'tạo bằng Google'));
    }

    public function test_tai_khoan_google_xoa_bang_cach_go_lai_email(): void
    {
        $user = User::create(['email' => 'bo.me@gmail.com', 'google_id' => 'google-123']);
        $token = $user->adminSession()['token'];

        $this->withToken($token)->deleteJson('/api/account', ['email' => 'khac@gmail.com'])->assertStatus(422);
        $this->withToken($token)->deleteJson('/api/account', ['email' => ' Bo.Me@gmail.com '])->assertNoContent();
        $this->assertSame(0, User::count());
    }

    public function test_trang_web_xoa_tai_khoan_huong_dan_tai_khoan_google(): void
    {
        User::create(['email' => 'bo.me@gmail.com', 'google_id' => 'google-123']);

        $this->post('/xoa-tai-khoan', ['email' => 'bo.me@gmail.com', 'password' => 'gi-cung-duoc'])
            ->assertSessionHasErrors(['email' => 'Tài khoản này tạo bằng Google nên chưa có mật khẩu. Xoá trong ứng dụng, '
                .'hoặc đặt mật khẩu ở trang Quên mật khẩu rồi quay lại đây.']);
        $this->assertSame(1, User::count());
    }

    public function test_dat_mat_khau_cho_tai_khoan_google_qua_quen_mat_khau(): void
    {
        $user = User::create(['email' => 'bo.me@gmail.com', 'google_id' => 'google-123']);
        $token = \Illuminate\Support\Facades\Password::createToken($user);

        $this->post('/dat-lai-mat-khau', [
            'token' => $token, 'email' => 'bo.me@gmail.com',
            'password' => 'mat-khau-moi-1', 'password_confirmation' => 'mat-khau-moi-1',
        ])->assertRedirect();
        $this->postJson('/api/login', ['email' => 'bo.me@gmail.com', 'password' => 'mat-khau-moi-1'])
            ->assertOk()->assertJsonPath('password', true);
    }
}
