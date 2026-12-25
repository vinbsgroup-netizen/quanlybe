<?php

use App\Http\Controllers\AccountController;
use App\Http\Controllers\ChildController;
use App\Http\Controllers\DeviceAdminController;
use App\Http\Controllers\DeviceController;
use App\Http\Controllers\GoogleLoginController;
use App\Http\Controllers\PasswordResetController;
use App\Http\Controllers\ReleaseController;
use Illuminate\Support\Facades\Route;

Route::get('release', ReleaseController::class);
Route::get('auth-options', [GoogleLoginController::class, 'options']);

// Giới hạn số lần thử để không dò được mật khẩu và mã liên kết.
Route::middleware('throttle:10,1')->group(function () {
    Route::post('register', [AccountController::class, 'register']);
    Route::post('login', [AccountController::class, 'login']);
    Route::post('device/link', [DeviceController::class, 'link']);
    Route::post('forgot-password', [PasswordResetController::class, 'api']);
    Route::post('google-login', [GoogleLoginController::class, 'exchange']);
});

// Tài khoản quản trị, dùng trên máy của bố mẹ.
Route::middleware(['auth:sanctum', 'ability:admin', 'throttle:120,1'])->group(function () {
    Route::post('logout', [AccountController::class, 'logout']);
    Route::delete('account', [AccountController::class, 'destroy']);

    Route::get('children', [ChildController::class, 'index']);
    Route::post('children', [ChildController::class, 'store']);
    Route::patch('children/{id}', [ChildController::class, 'update']);
    Route::delete('children/{id}', [ChildController::class, 'destroy']);
    Route::post('children/{id}/code', [ChildController::class, 'code']);

    // Thao tác lên một máy cụ thể của bé.
    Route::patch('devices/{id}', [DeviceAdminController::class, 'update']);
    Route::delete('devices/{id}', [DeviceAdminController::class, 'destroy']);
    Route::post('devices/{id}/grant', [DeviceAdminController::class, 'grant']);
    Route::post('devices/{id}/screen', [DeviceAdminController::class, 'screen']);
    Route::delete('devices/{id}/screen', [DeviceAdminController::class, 'stopScreen']);
    Route::post('devices/{id}/locate', [DeviceAdminController::class, 'locate']);
    Route::delete('devices/{id}/locate', [DeviceAdminController::class, 'stopLocate']);
});

// Máy của bé.
Route::middleware(['auth:sanctum', 'ability:device', 'throttle:60,1'])->group(function () {
    Route::post('device/sync', [DeviceController::class, 'sync']);
    Route::post('device/screen', [DeviceController::class, 'screen']);
    Route::post('device/location', [DeviceController::class, 'location']);
    Route::delete('device', [DeviceController::class, 'destroy']);
});
