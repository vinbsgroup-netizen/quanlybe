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
#[Fillable(['email', 'password'])]
#[Hidden(['password', 'remember_token'])]
class User extends Authenticatable
{
    /** @use HasFactory<UserFactory> */
    use HasApiTokens, HasFactory, Notifiable;

    protected function casts(): array
    {
        return ['password' => 'hashed'];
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
