<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('children', function (Blueprint $table) {
            $table->id();
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->string('name', 50);
            // Mặc định tắt: chỉ tài khoản quản trị mới bật được giám sát.
            $table->boolean('active')->default(false);
            $table->unsignedTinyInteger('session_minutes');
            $table->unsignedTinyInteger('required_count');
            $table->string('level', 20);
            $table->json('kinds');
            $table->unsignedInteger('grants')->default(0);
            $table->string('link_code_hash', 64)->nullable()->unique();
            $table->timestamp('link_code_expires_at')->nullable();
            $table->string('platform', 10)->nullable();
            $table->timestamp('linked_at')->nullable();
            $table->timestamp('seen_at')->nullable();
            // Chỉ giữ báo cáo mới nhất trong ngày, không lưu lịch sử.
            $table->json('report')->nullable();
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('children');
    }
};
