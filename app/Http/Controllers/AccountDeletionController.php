<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\RedirectResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;
use Illuminate\View\View;

/**
 * Trang web để bố mẹ xoá tài khoản mà không cần mở ứng dụng. Google Play bắt buộc có trang này với
 * ứng dụng cho tạo tài khoản.
 */
class AccountDeletionController extends Controller
{
    public function show(): View
    {
        return view('delete-account');
    }

    public function destroy(Request $request): RedirectResponse
    {
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);
        $user = User::firstWhere('email', mb_strtolower(trim($data['email'])));
        if ($user && ! $user->hasPassword()) {
            throw ValidationException::withMessages(['email' => 'Tài khoản này tạo bằng Google nên chưa có mật khẩu. '
                .'Xoá trong ứng dụng, hoặc đặt mật khẩu ở trang Quên mật khẩu rồi quay lại đây.']);
        }
        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages(['email' => 'Email hoặc mật khẩu chưa đúng.']);
        }
        $user->deleteWithChildren();

        return redirect()->route('delete-account')->with('deleted', true);
    }
}
