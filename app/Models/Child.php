<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\HasMany;

/**
 * Hồ sơ một bé: cài đặt bài tập dùng chung cho mọi máy của bé, và mã liên kết. Trạng thái của từng
 * máy nằm ở {@see Device}. Không có mật khẩu: máy đăng nhập bằng mã liên kết do bố mẹ tạo.
 */
#[Fillable(['name', 'active', 'session_minutes', 'required_count', 'level', 'kinds'])]
class Child extends Model
{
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
    ];

    protected function casts(): array
    {
        return [
            'active' => 'boolean',
            'kinds' => 'array',
            'link_code_expires_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        // Xoá bé thì xoá các máy của bé (kèm token và ảnh màn hình của từng máy).
        static::deleting(fn (Child $child) => $child->devices->each->delete());
    }

    public function devices(): HasMany
    {
        return $this->hasMany(Device::class);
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

    /** Đổi mã lấy hồ sơ bé. Mỗi mã chỉ dùng được một lần. Gọi xong thì tạo một máy mới cho bé. */
    public static function claimCode(string $code): ?self
    {
        $hash = self::hashCode($code);
        $child = self::where('link_code_hash', $hash)->where('link_code_expires_at', '>', now())->first();

        // Hai máy gửi cùng mã một lúc thì chỉ máy xoá được mã mới được nhận.
        $claimed = $child && self::whereKey($child->id)->where('link_code_hash', $hash)->update([
            'link_code_hash' => null,
            'link_code_expires_at' => null,
        ]);

        return $claimed ? $child->refresh() : null;
    }

    private static function hashCode(string $code): string
    {
        $plain = preg_replace('/[^A-Z0-9]/', '', strtoupper($code));

        return hash_hmac('sha256', $plain, config('app.key'));
    }

    /** Cài đặt dùng chung, gửi xuống mọi máy của bé. */
    public function settings(): array
    {
        return $this->only(['name', 'active', 'session_minutes', 'required_count', 'level', 'kinds']);
    }

    /** Phần hiện cho tài khoản quản trị: cài đặt chung kèm danh sách máy. */
    public function overview(): array
    {
        return [
            'id' => $this->id,
            ...$this->settings(),
            'devices' => $this->devices->map->overview()->values()->all(),
        ];
    }
}
