<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Auth\Events\PasswordReset;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Password;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;
use Throwable;

/**
 * Quên mật khẩu: máy chủ gửi thư có đường dẫn, bố mẹ bấm vào rồi đặt mật khẩu mới trên trang web.
 * Ứng dụng gọi `POST /api/forgot-password`; trang `/quen-mat-khau` làm việc tương tự trên trình duyệt.
 */
class PasswordResetController extends Controller
{
    private const FAILED = 'Chưa gửi được thư. Thử lại sau ít phút nhé.';

    /** Ứng dụng xin gửi thư. */
    public function api(Request $request): JsonResponse
    {
        if (! $this->sendLink($this->email($request))) {
            return response()->json(['message' => self::FAILED], 503);
        }

        return response()->json(['message' => $this->sentMessage()]);
    }

    public function showRequest(): View
    {
        return view('forgot-password');
    }

    public function sendWeb(Request $request): RedirectResponse
    {
        if (! $this->sendLink($this->email($request))) {
            return back()->withInput()->withErrors(['email' => self::FAILED]);
        }

        return back()->with('sent', $this->sentMessage());
    }

    public function showReset(Request $request, string $token): View
    {
        return view('reset-password', ['token' => $token, 'email' => (string) $request->query('email')]);
    }

    public function reset(Request $request): RedirectResponse
    {
        $this->lowercaseEmail($request);
        $data = $request->validate([
            'token' => ['required', 'string'],
            'email' => ['required', 'email'],
            'password' => ['required', 'string', 'min:8', 'max:72', 'confirmed'],
        ], [
            'password.min' => 'Mật khẩu cần ít nhất 8 ký tự.',
            'password.confirmed' => 'Hai lần nhập mật khẩu chưa giống nhau.',
        ]);

        $status = Password::reset($data, function (User $user, string $password) {
            $user->forceFill(['password' => $password])->save();
            // Ai đang đăng nhập bằng mật khẩu cũ đều phải đăng nhập lại. Máy của bé không bị ảnh hưởng.
            $user->tokens()->delete();
            event(new PasswordReset($user));
        });
        if ($status !== Password::PasswordReset) {
            throw ValidationException::withMessages([
                'email' => 'Đường dẫn đã hết hạn hoặc đã dùng rồi. Xin gửi thư mới ở trang Quên mật khẩu.',
            ]);
        }

        return redirect()->route('password.request')->with('reset', true);
    }

    /**
     * Trả lời giống nhau dù email có tài khoản hay không, và dù vừa gửi trong một phút trước, để không
     * ai dò được email nào đã đăng ký.
     */
    private function sendLink(string $email): bool
    {
        try {
            Password::sendResetLink(['email' => $email]);

            return true;
        } catch (Throwable $error) {
            report($error);

            return false;
        }
    }

    private function sentMessage(): string
    {
        $minutes = config('auth.passwords.users.expire');
        $from = config('mail.from.address');

        return "Nếu email này có tài khoản VinBS Kids, thư đặt lại mật khẩu vừa được gửi tới, từ địa chỉ $from. "
            ."Đường dẫn trong thư dùng được $minutes phút. Chưa thấy thư thì xem mục Thư rác.";
    }

    private function email(Request $request): string
    {
        $this->lowercaseEmail($request);

        return $request->validate(['email' => ['required', 'email', 'max:255']])['email'];
    }

    private function lowercaseEmail(Request $request): void
    {
        $email = $request->input('email');
        if (is_string($email)) {
            $request->merge(['email' => mb_strtolower(trim($email))]);
        }
    }
}
