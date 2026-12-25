<?php

namespace App\Models;

use Database\Factories\UserFactory;
use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Hidden;
use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;
use Illuminate\Support\Facades\DB;
use Laravel\Sanctum\HasApiTokens;

/** Tài khoản quản trị của bố mẹ. */
#[Fillable(['email', 'password', 'google_id'])]
#[Hidden(['password', 'remember_token', 'google_id'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    protected function casts(): array
    {
        return ['password' => 'hashed'];
    }

    /** Tài khoản tạo bằng Google chưa có mật khẩu, tới khi bố mẹ đặt qua "Quên mật khẩu?". */
    public function hasPassword(): bool
    {
        return filled($this->password);
    }

    /** Phiên đăng nhập mới trên máy của bố mẹ. */
    public function adminSession(): array
    {
        return [
            'token' => $this->createToken('admin', ['admin'])->plainTextToken,
            'email' => $this->email,
            'password' => $this->hasPassword(),
        ];
    }

    public function children(): HasMany
    {
        return $this->hasMany(Child::class);
    }

    /** Xoá tài khoản cùng mọi tài khoản con. Máy của các bé tự gỡ liên kết ở lần đồng bộ tới. */
    public function deleteWithChildren(): void
    {
        DB::transaction(function () {
            $this->children->each->delete();
            $this->tokens()->delete();
            $this->delete();
        });
    }
}
