<?php

namespace App\Http\Controllers;

use App\Models\User;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Support\Facades\DB;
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

        return $this->session($user);
    }

    public function login(Request $request): array
    {
        $this->lowercaseEmail($request);
        $data = $request->validate([
            'email' => ['required', 'email'],
            'password' => ['required', 'string'],
        ]);
        $user = User::firstWhere('email', $data['email']);
        if (! $user || ! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages(['email' => 'Email hoặc mật khẩu chưa đúng.']);
        }

        return $this->session($user);
    }

    public function logout(Request $request): Response
    {
        $request->user()->currentAccessToken()->delete();

        return response()->noContent();
    }

    /** Xoá tài khoản quản trị cùng mọi tài khoản con. Máy của các bé tự gỡ liên kết ở lần đồng bộ tới. */
    public function destroy(Request $request): Response
    {
        $data = $request->validate(['password' => ['required', 'string']]);
        $user = $request->user();
        if (! Hash::check($data['password'], $user->password)) {
            throw ValidationException::withMessages(['password' => 'Mật khẩu chưa đúng.']);
        }
        DB::transaction(function () use ($user) {
            $user->children->each->delete();
            $user->tokens()->delete();
            $user->delete();
        });

        return response()->noContent();
    }

    private function session(User $user): array
    {
        return [
            'token' => $user->createToken('admin', ['admin'])->plainTextToken,
            'email' => $user->email,
        ];
    }

    private function lowercaseEmail(Request $request): void
    {
        $email = $request->input('email');
        if (is_string($email)) {
            $request->merge(['email' => mb_strtolower(trim($email))]);
        }
    }
}
