<?php

use App\Http\Controllers\AccountDeletionController;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => 'Máy chủ Quản Lý Bé đang chạy.');

// Hai trang Google Play bắt buộc. Ứng dụng và trang Play Console trỏ tới các địa chỉ này.
Route::view('chinh-sach-quyen-rieng-tu', 'privacy')->name('privacy');
Route::get('xoa-tai-khoan', [AccountDeletionController::class, 'show'])->name('delete-account');
Route::post('xoa-tai-khoan', [AccountDeletionController::class, 'destroy'])->middleware('throttle:10,1');
