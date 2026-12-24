@extends('layouts.page')

@section('title', 'Đặt mật khẩu mới')

@section('content')
<h1>Đặt mật khẩu mới</h1>
<p class="meta">Chọn mật khẩu mới cho tài khoản VinBS Kids.</p>

@if ($errors->any())
    <p class="note error">{{ $errors->first() }}</p>
@endif

<form method="post" action="{{ route('password.update') }}">
    @csrf
    <input type="hidden" name="token" value="{{ $token }}">
    <label for="email">Email tài khoản</label>
    <input id="email" name="email" type="email" value="{{ old('email', $email) }}" autocomplete="username" required>
    <label for="password">Mật khẩu mới</label>
    <input id="password" name="password" type="password" minlength="8" maxlength="72" autocomplete="new-password" required>
    <p class="hint">Ít nhất 8 ký tự.</p>
    <label for="password_confirmation">Nhập lại mật khẩu mới</label>
    <input id="password_confirmation" name="password_confirmation" type="password" minlength="8" maxlength="72"
           autocomplete="new-password" required>
    <button type="submit" class="primary">Lưu mật khẩu mới</button>
</form>

<p>Lưu xong, mọi máy của bố mẹ đang đăng nhập tài khoản này phải đăng nhập lại bằng mật khẩu mới. Máy của bé vẫn
    được giám sát như cũ.</p>
@endsection
