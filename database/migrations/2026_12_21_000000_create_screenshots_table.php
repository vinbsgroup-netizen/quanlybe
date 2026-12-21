<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('children', function (Blueprint $table) {
            // Bố mẹ đang mở trang xem màn hình tới lúc này. Hết hạn thì máy của bé thôi gửi ảnh.
            $table->timestamp('watch_until')->nullable();
        });

        // Chỉ giữ ảnh mới nhất của mỗi bé, xoá khi bố mẹ đóng trang hoặc sau vài phút.
        Schema::create('screenshots', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_id')->unique()->constrained('children')->cascadeOnDelete();
            // Ảnh JPEG mã hoá base64, để chạy được cả trên SQLite lẫn MySQL.
            $table->longText('image');
            $table->string('app', 200)->nullable();
            $table->timestamp('taken_at')->index();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('screenshots');
        Schema::table('children', function (Blueprint $table) {
            $table->dropColumn('watch_until');
        });
    }
};
