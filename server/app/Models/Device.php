<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasOne;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Laravel\Sanctum\HasApiTokens;

/**
 * Một máy của bé. Mỗi bé có nhiều máy; mỗi máy tự tính giờ chơi riêng và gửi báo cáo riêng. Cài đặt
 * bài tập dùng chung lấy từ {@see Child}. Máy đăng nhập bằng token, nên là Authenticatable.
 */
#[Fillable(['name', 'platform'])]
class Device extends Authenticatable
{
    use HasApiTokens;

    /** Bố mẹ đóng trang xem màn hình/vị trí mà không báo, thì máy thôi gửi sau chừng này giây. */
    public const WATCH_SECONDS = 30;

    protected function casts(): array
    {
        return [
            'linked_at' => 'datetime',
            'seen_at' => 'datetime',
            'report' => 'array',
            'watch_until' => 'datetime',
            'locate_until' => 'datetime',
            'latitude' => 'float',
            'longitude' => 'float',
            'accuracy' => 'float',
            'located_at' => 'datetime',
        ];
    }

    protected static function booted(): void
    {
        static::deleting(function (Device $device) {
            $device->tokens()->delete();
            $device->screenshot()->delete();
        });
    }

    public function child(): BelongsTo
    {
        return $this->belongsTo(Child::class);
    }

    public function screenshot(): HasOne
    {
        return $this->hasOne(Screenshot::class);
    }

    /** Bố mẹ đang mở trang xem màn hình của máy này. */
    public function watched(): bool
    {
        return (bool) $this->watch_until?->isFuture();
    }

    /** Bố mẹ đang mở trang vị trí của máy này. */
    public function located(): bool
    {
        return (bool) $this->locate_until?->isFuture();
    }

    /** Vị trí mới nhất, hoặc null nếu máy chưa gửi lần nào. */
    public function location(): ?array
    {
        if ($this->located_at === null) {
            return null;
        }

        return [
            'lat' => $this->latitude,
            'lng' => $this->longitude,
            'accuracy' => $this->accuracy,
            'at' => $this->located_at->getTimestampMs(),
        ];
    }

    /** Phần gửi xuống máy: cài đặt dùng chung của bé, cộng trạng thái riêng của máy này. */
    public function config(): array
    {
        return [
            ...$this->child->settings(),
            'grants' => $this->grants,
            // Máy chụp và gửi màn hình mỗi vài giây khi giá trị này là true.
            'watch' => $this->watched(),
            // Máy gửi vị trí mỗi vài giây khi giá trị này là true.
            'locate' => $this->located(),
        ];
    }

    /** Phần hiện cho tài khoản quản trị. */
    public function overview(): array
    {
        return [
            'id' => $this->id,
            'name' => $this->name,
            'platform' => $this->platform,
            'grants' => $this->grants,
            'linked_at' => $this->linked_at,
            'seen_at' => $this->seen_at,
            'report' => $this->report,
            'location' => $this->location(),
        ];
    }
}
