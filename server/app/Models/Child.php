<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

/**
 * Tài khoản con. Không có mật khẩu: máy của bé đăng nhập bằng mã liên kết do tài khoản quản trị tạo.
 */
#[Fillable(['name', 'active', 'session_minutes', 'required_count', 'level', 'kinds'])]
class Child extends Authenticatable
{
    use HasApiTokens;

    // Các giá trị này phải trùng tên enum Level và ExerciseKind trong ứng dụng.
    public const LEVELS = ['preschool', 'grade1', 'grade2', 'grade3'];

    public const KINDS = ['readNumber', 'readText', 'math'];

    // Bỏ các ký tự dễ nhìn nhầm: 0/O, 1/I/L.
    private const CODE_ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

    private const CODE_MINUTES = 15;

    protected $table = 'children';

    protected $attributes = [
        'active' => false,
        'session_minutes' => 15,
        'required_count' => 3,
        'level' => 'grade1',
        'kinds' => '["readNumber","readText","math"]',
        'grants' => 0,
    ];

    protected function casts(): array
    {
        return [
            'active' => 'boolean',
            'kinds' => 'array',
            'report' => 'array',
            'link_code_expires_at' => 'datetime',
            'linked_at' => 'datetime',
            'seen_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::deleting(fn (Child $child) => $child->tokens()->delete());
    }

    /** Tạo mã liên kết mới, mã cũ hết hiệu lực. Máy chủ chỉ giữ bản băm. */
    public function newLinkCode(): string
    {
        $code = '';
        for ($i = 0; $i < 8; $i++) {
            $code .= self::CODE_ALPHABET[random_int(0, strlen(self::CODE_ALPHABET) - 1)];
        }
        $this->forceFill([
            'link_code_hash' => self::hashCode($code),
            'link_code_expires_at' => now()->addMinutes(self::CODE_MINUTES),
        ])->save();

        return substr($code, 0, 4).'-'.substr($code, 4);
    }

    /** Đổi mã lấy tài khoản con. Mỗi mã chỉ dùng được một lần. */
    public static function claim(string $code, string $platform): ?self
    {
        $hash = self::hashCode($code);
        $child = self::where('link_code_hash', $hash)->where('link_code_expires_at', '>', now())->first();

        // Hai máy gửi cùng mã một lúc thì chỉ máy xoá được mã mới được nhận.
        $claimed = $child && self::whereKey($child->id)->where('link_code_hash', $hash)->update([
            'link_code_hash' => null,
            'link_code_expires_at' => null,
            'platform' => $platform,
            'linked_at' => now(),
            'seen_at' => now(),
            'report' => null,
        ]);

        return $claimed ? $child->refresh() : null;
    }

    private static function hashCode(string $code): string
    {
        $plain = preg_replace('/[^A-Z0-9]/', '', strtoupper($code));

        return hash_hmac('sha256', $plain, config('app.key'));
    }

    public function unlinkDevice(): void
    {
        $this->tokens()->delete();
        $this->forceFill(['platform' => null, 'linked_at' => null, 'seen_at' => null, 'report' => null])->save();
    }

    /** Phần gửi xuống máy của bé. */
    public function config(): array
    {
        return $this->only(['name', 'active', 'session_minutes', 'required_count', 'level', 'kinds', 'grants']);
    }

    /** Phần hiện cho tài khoản quản trị. */
    public function overview(): array
    {
        return ['id' => $this->id, ...$this->config(), ...$this->only(['platform', 'linked_at', 'seen_at', 'report'])];
    }
}
