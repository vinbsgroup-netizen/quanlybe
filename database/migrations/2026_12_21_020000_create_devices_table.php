<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

/**
 * Một bé dùng được nhiều máy. Trước đây mọi trạng thái của máy (báo cáo, vị trí, ảnh màn hình, token)
 * nằm ngay trên hàng children, nên mỗi bé chỉ gắn một máy. Chuyển các trạng thái đó sang bảng devices;
 * children chỉ còn giữ cài đặt dùng chung (số phút, số bài, trình độ, dạng bài) và mã liên kết.
 */
return new class extends Migration
{
    public function up(): void
    {
        Schema::create('devices', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_id')->constrained()->cascadeOnDelete();
            // Tên bố mẹ đặt để phân biệt các máy, ví dụ "điện thoại", "máy tính bảng".
            $table->string('name', 50)->nullable();
            $table->string('platform', 10)->nullable();
            $table->unsignedInteger('grants')->default(0);
            $table->timestamp('linked_at')->nullable();
            $table->timestamp('seen_at')->nullable();
            $table->json('report')->nullable();
            $table->timestamp('watch_until')->nullable();
            $table->timestamp('locate_until')->nullable();
            $table->double('latitude')->nullable();
            $table->double('longitude')->nullable();
            $table->float('accuracy')->nullable();
            $table->timestamp('located_at')->nullable();
            $table->timestamps();
        });

        // Dời máy đang gắn với từng bé sang bảng mới, và trỏ token của máy sang hàng device mới.
        foreach (DB::table('children')->whereNotNull('linked_at')->get() as $child) {
            $deviceId = DB::table('devices')->insertGetId([
                'child_id' => $child->id,
                'platform' => $child->platform,
                'grants' => $child->grants ?? 0,
                'linked_at' => $child->linked_at,
                'seen_at' => $child->seen_at,
                'report' => $child->report,
                'watch_until' => $child->watch_until ?? null,
                'locate_until' => $child->locate_until ?? null,
                'latitude' => $child->latitude ?? null,
                'longitude' => $child->longitude ?? null,
                'accuracy' => $child->accuracy ?? null,
                'located_at' => $child->located_at ?? null,
                'created_at' => now(),
                'updated_at' => now(),
            ]);
            DB::table('personal_access_tokens')
                ->where('tokenable_type', 'App\\Models\\Child')
                ->where('tokenable_id', $child->id)
                ->update(['tokenable_type' => 'App\\Models\\Device', 'tokenable_id' => $deviceId]);
        }

        // Ảnh màn hình giờ thuộc về máy, không thuộc bé. Ảnh chỉ sống vài phút nên dựng lại là đủ.
        Schema::dropIfExists('screenshots');
        Schema::create('screenshots', function (Blueprint $table) {
            $table->id();
            $table->foreignId('device_id')->unique()->constrained()->cascadeOnDelete();
            $table->longText('image');
            $table->string('app', 200)->nullable();
            $table->timestamp('taken_at')->index();
        });

        Schema::table('children', function (Blueprint $table) {
            $table->dropColumn([
                'platform', 'linked_at', 'seen_at', 'report', 'grants',
                'watch_until', 'locate_until', 'latitude', 'longitude', 'accuracy', 'located_at',
            ]);
        });
    }

    public function down(): void
    {
        Schema::table('children', function (Blueprint $table) {
            $table->string('platform', 10)->nullable();
            $table->unsignedInteger('grants')->default(0);
            $table->timestamp('linked_at')->nullable();
            $table->timestamp('seen_at')->nullable();
            $table->json('report')->nullable();
            $table->timestamp('watch_until')->nullable();
            $table->timestamp('locate_until')->nullable();
            $table->double('latitude')->nullable();
            $table->double('longitude')->nullable();
            $table->float('accuracy')->nullable();
            $table->timestamp('located_at')->nullable();
        });

        // Đưa máy đầu tiên của mỗi bé trở lại hàng children, và trỏ token về lại Child.
        foreach (DB::table('devices')->orderBy('id')->get()->groupBy('child_id') as $childId => $devices) {
            $device = $devices->first();
            DB::table('children')->where('id', $childId)->update([
                'platform' => $device->platform,
                'grants' => $device->grants,
                'linked_at' => $device->linked_at,
                'seen_at' => $device->seen_at,
                'report' => $device->report,
                'watch_until' => $device->watch_until,
                'locate_until' => $device->locate_until,
                'latitude' => $device->latitude,
                'longitude' => $device->longitude,
                'accuracy' => $device->accuracy,
                'located_at' => $device->located_at,
            ]);
            DB::table('personal_access_tokens')
                ->where('tokenable_type', 'App\\Models\\Device')
                ->where('tokenable_id', $device->id)
                ->update(['tokenable_type' => 'App\\Models\\Child', 'tokenable_id' => $childId]);
        }

        Schema::dropIfExists('screenshots');
        Schema::create('screenshots', function (Blueprint $table) {
            $table->id();
            $table->foreignId('child_id')->unique()->constrained('children')->cascadeOnDelete();
            $table->longText('image');
            $table->string('app', 200)->nullable();
            $table->timestamp('taken_at')->index();
        });

        Schema::dropIfExists('devices');
    }
};
