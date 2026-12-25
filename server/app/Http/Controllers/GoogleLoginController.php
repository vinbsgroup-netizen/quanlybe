<?php

namespace App\Http\Controllers;

use App\Models\User;
use App\Services\GoogleOAuthClient;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Str;
use Illuminate\Validation\ValidationException;
use RuntimeException;

/**
 * Đăng nhập bằng Google từ ứng dụng:
 * 1. Ứng dụng mở /auth/google?challenge=... trong tab Chrome. challenge là SHA-256 của một chuỗi bí mật
 *    (verifier) chỉ ứng dụng giữ.
 * 2. Google trả về /auth/google/callback. Máy chủ tìm hoặc tạo tài khoản theo email Google rồi chuyển tab về
 *    ứng dụng (com.vinbs.quanlybe://google?code=...) kèm mã dùng một lần.
 * 3. Ứng dụng gửi mã cùng verifier lên /api/google-login để nhận phiên đăng nhập. Ứng dụng khác có bắt được
 *    đường dẫn ở bước 2 cũng không có verifier nên không dùng được mã.
 */
class GoogleLoginController extends Controller
{
    public const APP_CALLBACK = 'com.vinbs.quanlybe://google';

    public function __construct(private GoogleOAuthClient $google) {}

    /** Ứng dụng hỏi để biết có hiện nút Google không. */
    public function options(): array
    {
        return ['google' => $this->google->configured()];
    }

    public function redirect(Request $request): RedirectResponse
    {
        $challenge = (string) $request->query('challenge', '');
        if (! preg_match('/^[A-Za-z0-9_-]{43}$/', $challenge)) {
            return $this->back(error: 'Ứng dụng cần cập nhật để đăng nhập bằng Google.');
        }
        if (! $this->google->configured()) {
            return $this->back(error: 'Máy chủ chưa bật đăng nhập bằng Google.');
        }
        $state = Str::random(40);
        Cache::put("google-state:$state", $challenge, now()->addMinutes(10));

        return redirect()->away($this->google->authorizationUrl($state));
    }

    public function callback(Request $request): RedirectResponse
    {
        $challenge = Cache::pull('google-state:'.$request->query('state', ''));
        if ($request->filled('error')) {
            return $this->back(error: 'Chưa đăng nhập bằng Google.');
        }
        if (! is_string($challenge)) {
            return $this->back(error: 'Phiên đăng nhập Google đã hết hạn. Thử lại nhé.');
        }
        if (! $request->filled('code')) {
            return $this->back(error: 'Google chưa xác nhận được tài khoản. Thử lại nhé.');
        }

        try {
            $google = $this->google->userFromAuthorizationCode((string) $request->query('code'));
        } catch (RuntimeException $error) {
            report($error);

            return $this->back(error: $error->getMessage());
        }
        if (! $google['email_verified']) {
            return $this->back(error: 'Email của tài khoản Google này chưa được xác minh.');
        }

        $user = $this->findOrCreate($google);
        $code = Str::random(48);
        Cache::put("google-login:$code", ['user' => $user->id, 'challenge' => $challenge], now()->addMinutes(5));

        return $this->back(code: $code);
    }

    /** Đổi mã dùng một lần lấy phiên đăng nhập. */
    public function exchange(Request $request): array
    {
        $data = $request->validate([
            'code' => ['required', 'string', 'max:100'],
            'verifier' => ['required', 'string', 'max:200'],
        ]);
        $login = Cache::pull('google-login:'.$data['code']);
        $challenge = rtrim(strtr(base64_encode(hash('sha256', $data['verifier'], true)), '+/', '-_'), '=');
        $user = is_array($login) && hash_equals($login['challenge'], $challenge) ? User::find($login['user']) : null;
        if (! $user) {
            throw ValidationException::withMessages(['code' => 'Đăng nhập bằng Google chưa xong. Thử lại nhé.']);
        }

        return $user->adminSession();
    }

    /**
     * Email Google đã có tài khoản (đăng ký bằng mật khẩu) thì gắn Google vào tài khoản đó, vì Google đã xác
     * minh email. Chưa có thì tạo tài khoản mới, không mật khẩu.
     *
     * @param  array{id: string, email: string, email_verified: bool}  $google
     */
    private function findOrCreate(array $google): User
    {
        $user = User::where('google_id', $google['id'])->first() ?? User::firstWhere('email', $google['email']);
        if ($user) {
            $user->forceFill(['google_id' => $google['id']])->save();

            return $user;
        }

        return User::create(['email' => $google['email'], 'google_id' => $google['id']]);
    }

    private function back(?string $code = null, ?string $error = null): RedirectResponse
    {
        $query = http_build_query(array_filter(['code' => $code, 'error' => $error]), '', '&', PHP_QUERY_RFC3986);

        return redirect()->away(self::APP_CALLBACK.'?'.$query);
    }
}
