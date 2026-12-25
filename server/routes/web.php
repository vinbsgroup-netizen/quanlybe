<?php

use App\Http\Controllers\AccountDeletionController;
use App\Http\Controllers\GoogleLoginController;
use App\Http\Controllers\PasswordResetController;
use Illuminate\Support\Facades\Route;

Route::get('/', fn () => 'Máy chủ VinBS Kids đang chạy.');

// Hai trang Google Play bắt buộc. Ứng dụng và trang Play Console trỏ tới các địa chỉ này.
Route::view('chinh-sach-quyen-rieng-tu', 'privacy')->name('privacy');
Route::get('xoa-tai-khoan', [AccountDeletionController::class, 'show'])->name('delete-account');
Route::post('xoa-tai-khoan', [AccountDeletionController::class, 'destroy'])->middleware('throttle:10,1');

// Quên mật khẩu: thư có đường dẫn tới trang đặt mật khẩu mới. Tên route theo quy ước của Laravel.
Route::get('quen-mat-khau', [PasswordResetController::class, 'showRequest'])->name('password.request');
Route::post('quen-mat-khau', [PasswordResetController::class, 'sendWeb'])
    ->middleware('throttle:5,1')->name('password.email');
Route::get('dat-lai-mat-khau/{token}', [PasswordResetController::class, 'showReset'])->name('password.reset');
Route::post('dat-lai-mat-khau', [PasswordResetController::class, 'reset'])
    ->middleware('throttle:10,1')->name('password.update');

// Đăng nhập bằng Google từ ứng dụng, mở trong tab Chrome. Xem GoogleLoginController.
Route::get('auth/google', [GoogleLoginController::class, 'redirect'])->middleware('throttle:20,1')->name('google.redirect');
Route::get('auth/google/callback', [GoogleLoginController::class, 'callback'])->name('google.callback');
