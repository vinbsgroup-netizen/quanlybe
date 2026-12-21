<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('children', function (Blueprint $table) {
            // Bố mẹ đang mở trang vị trí tới lúc này. Hết hạn thì máy của bé thôi gửi vị trí.
            $table->timestamp('locate_until')->nullable();
            // Vị trí mới nhất máy của bé gửi lên. Chỉ giữ một điểm, ghi đè mỗi lần.
            $table->double('latitude')->nullable();
            $table->double('longitude')->nullable();
            // Bán kính sai số, tính bằng mét.
            $table->float('accuracy')->nullable();
            $table->timestamp('located_at')->nullable();
        });
    }

    public function down(): void
    {
        Schema::table('children', function (Blueprint $table) {
            $table->dropColumn(['locate_until', 'latitude', 'longitude', 'accuracy', 'located_at']);
        });
    }
};
