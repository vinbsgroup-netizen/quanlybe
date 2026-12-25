<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\Hash;
use Illuminate\Validation\ValidationException;

class AccountController extends Controller
{
    public function register(Request $request): array
    {
        $this->lowercaseEmail($request);
        $user = User::create($request->validate([
            'email' => ['required', 'email', 'max:255', 'unique:users'],
            'password' => ['required', 'string', 'min:8', 'max:72'],
        ]));

        return $user->adminSession();
    }

    public function login(Request $request): array
    {
        $this->lowercaseEmail($request);
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);
        $user = User::firstWhere('email', $data['email']);
        if ($user && ! $user->hasPassword()) {
            throw ValidationException::withMessages(['email' => 'Tài khoản này tạo bằng Google. Bấm “Tiếp tục với '
                .'Google”, hoặc “Quên mật khẩu?” để đặt mật khẩu.']);
        }
        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages(['email' => 'Email hoặc mật khẩu chưa đúng.']);
        }

        return $user->adminSession();
    }

    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }

    public function destroy(Request $request): Response
    {
        $user = $request->user();
        if ($user->hasPassword()) {
            $data = $request->validate(['password' => ['required', 'string']]);
            if (! Hash::check($data['password'], $user->password)) {
                throw ValidationException::withMessages(['password' => 'Mật khẩu chưa đúng.']);
            }
        } else {
            // Tài khoản tạo bằng Google không có mật khẩu: xác nhận bằng cách gõ lại email.
            $data = $request->validate(['email' => ['required', 'string']]);
            if (mb_strtolower(trim($data['email'])) !== $user->email) {
                throw ValidationException::withMessages(['email' => 'Email chưa đúng với tài khoản này.']);
            }
        }
        $user->deleteWithChildren();

        return response()->noContent();
    }

    private function lowercaseEmail(Request $request): void
    {
        $email = $request->input('email');
        if (is_string($email)) {
            $request->merge(['email' => mb_strtolower(trim($email))]);
        }
    }
}
