@extends('layouts.page')

@section('title', 'Quên mật khẩu')

@section('content')
<h1>Quên mật khẩu Quản Lý Bé</h1>
<p class="meta">Forgot your Quản Lý Bé password? English below.</p>

@if (session('reset'))
    <p class="note ok">Đã đặt mật khẩu mới. Mở Quản Lý Bé trên máy của bố mẹ và đăng nhập bằng mật khẩu mới.</p>
@else
    @if (session('sent'))
        <p class="note ok">{{ session('sent') }}</p>
    @endif
    @if ($errors->any())
        <p class="note error">{{ $errors->first() }}</p>
    @endif

    <p>Nhập email của tài khoản quản trị. Chúng tôi gửi tới email đó một thư có đường dẫn để đặt mật khẩu mới.</p>
    <form method="post" action="{{ route('password.email') }}">
        @csrf
        <label for="email">Email tài khoản</label>
        <input id="email" name="email" type="email" value="{{ old('email') }}" autocomplete="username" required>
        <button type="submit" class="primary">Gửi thư đặt lại mật khẩu</button>
    </form>

    <p>Không còn dùng được email đó? Gửi email tới <a href="mailto:vinbsgroup@gmail.com">vinbsgroup@gmail.com</a>,
        nói rõ email đã đăng ký, để được giúp.</p>
@endif

<hr>
<h2>English</h2>
<p>Enter the email of your parent account above and press the button. We send that address a link to set a new
    password. The link works for {{ config('auth.passwords.users.expire') }} minutes. After the reset, every parent
    phone signed in to the account has to sign in again; child devices stay supervised.</p>
@endsection
