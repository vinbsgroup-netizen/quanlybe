@extends('layouts.page')

@section('title', 'Xoá tài khoản')

@section('content')
<h1>Xoá tài khoản Quản Lý Bé</h1>
<p class="meta">Delete your Quản Lý Bé account. English below.</p>

@if (session('deleted'))
    <p class="note ok">Đã xoá tài khoản cùng mọi dữ liệu của các bé. Máy của bé sẽ tự gỡ liên kết ở lần đồng bộ tới.</p>
@endif

<p>Xoá tài khoản của bố mẹ thì những dữ liệu sau bị xoá ngay khỏi máy chủ, không khôi phục được:</p>
<ul>
    <li>email và mật khẩu của bố mẹ;</li>
    <li>mọi tài khoản con: tên, cài đặt, báo cáo giờ chơi, câu hỏi và câu trả lời của bé;</li>
    <li>mọi phiên đăng nhập. Máy của bé thôi bị giám sát ở lần đồng bộ tới.</li>
</ul>
<p>Chúng tôi không giữ lại dữ liệu nào sau khi xoá. Riêng bản sao lưu định kỳ của máy chủ, nếu có, sẽ được
    ghi đè theo chu kỳ sao lưu.</p>

<h2>Cách 1: trong ứng dụng</h2>
<p>Trên máy của bố mẹ, mở Quản Lý Bé, chọn mục <strong>Cài đặt</strong> ở thanh dưới cùng, bấm <strong>Xoá tài
    khoản</strong> rồi nhập mật khẩu.</p>

<h2>Cách 2: ngay trên trang này</h2>
@if ($errors->any())
    <p class="note error">{{ $errors->first() }}</p>
@endif
<form method="post" action="{{ route('delete-account') }}">
    @csrf
    <label for="email">Email tài khoản</label>
    <input id="email" name="email" type="email" value="{{ old('email') }}" autocomplete="username" required>
    <label for="password">Mật khẩu</label>
    <input id="password" name="password" type="password" autocomplete="current-password" required>
    <button type="submit" onclick="return confirm('Xoá hẳn tài khoản và dữ liệu của các bé?')">Xoá tài khoản</button>
</form>

<h2>Cách 3: quên mật khẩu</h2>
<p>Đặt mật khẩu mới ở trang <a href="{{ route('password.request') }}">Quên mật khẩu</a>, rồi xoá theo cách 1 hoặc 2.</p>
<p>Không còn dùng được email đó thì gửi email từ chính địa chỉ đã đăng ký tới <a href="mailto:vinbsgroup@gmail.com?subject=Xo%C3%A1%20t%C3%A0i%20kho%E1%BA%A3n%20Qu%E1%BA%A3n%20L%C3%BD%20B%C3%A9">vinbsgroup@gmail.com</a>
    với tiêu đề "Xoá tài khoản Quản Lý Bé". Chúng tôi xoá trong vòng 7 ngày và trả lời khi xong.</p>

<p>Muốn xoá dữ liệu lưu trên điện thoại (mã PIN, cài đặt), hãy gỡ ứng dụng.</p>

<hr>
<h2>English</h2>
<p>Deleting a parent account immediately and permanently removes from our server: the parent's email and
    password, every child profile (name, settings, play-time report, exercise questions and answers) and all
    sign-in sessions. Linked child devices stop being supervised at their next sync. No data is kept after
    deletion, except in periodic server backups, if any, until they are overwritten.</p>
<ul>
    <li><strong>In the app:</strong> on the parent's phone, open the "Cài đặt" (Settings) tab at the bottom, tap "Xoá tài khoản"
        (Delete account), then enter your password.</li>
    <li><strong>On this page:</strong> enter your email and password in the form above and press "Xoá tài khoản".</li>
    <li><strong>Forgot your password:</strong> set a new one on the <a href="{{ route('password.request') }}">Forgot
        password</a> page, then delete as above. If you can no longer use that email, write to
        <a href="mailto:vinbsgroup@gmail.com">vinbsgroup@gmail.com</a> from the registered address with the subject
        "Delete Quản Lý Bé account". We delete it within 7 days.</li>
</ul>
@endsection
