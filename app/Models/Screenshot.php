<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;

/** Ảnh màn hình mới nhất của máy một bé, chụp khi bố mẹ đang xem. */
#[Fillable(['image', 'app', 'taken_at'])]
class Screenshot extends Model
{
    /** Ảnh cũ hơn mức này bị xoá, kể cả khi bố mẹ chưa đóng trang xem màn hình. */
    public const KEEP_MINUTES = 5;

    /** Độ dài tối đa của ảnh sau khi mã hoá base64, khoảng 1 MB ảnh JPEG. */
    public const MAX_BASE64 = 1_400_000;

    public $timestamps = false;

    protected function casts(): array
    {
        return ['taken_at' => 'datetime'];
    }

    public static function dropExpired(): void
    {
        self::where('taken_at', '<', now()->subMinutes(self::KEEP_MINUTES))->delete();
    }

    /** Phần gửi cho tài khoản quản trị. Không kèm ảnh nếu bố mẹ đã có ảnh này rồi. */
    public function view(int $after): array
    {
        $taken = $this->taken_at->getTimestampMs();

        return ['taken_at' => $taken, 'app' => $this->app, ...($taken > $after ? ['image' => $this->image] : [])];
    }
}
