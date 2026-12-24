<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>@yield('title') · VinBS Kids</title>
    <style>
        :root { color-scheme: light; --brand: #0f4d3b; --leaf: #1e8a63; --ink: #14231d; --muted: #5e6e68; --line: #e0e7e3; }
        * { box-sizing: border-box; }
        body { margin: 0; font: 17px/1.65 system-ui, -apple-system, "Segoe UI", Roboto, sans-serif; color: var(--ink); background: #f4f7f5; }
        header { background: var(--brand); color: #fff; padding: 20px 0; }
        header a { color: #fff; text-decoration: none; font-weight: 700; font-size: 20px; }
        .wrap { max-width: 760px; margin: 0 auto; padding: 0 20px; }
        main { background: #fff; margin: 24px auto 48px; padding: 8px 28px 28px; border-radius: 20px; border: 1px solid var(--line); }
        h1 { font-size: 28px; line-height: 1.3; margin: 24px 0 4px; }
        h2 { font-size: 21px; margin: 32px 0 8px; }
        h3 { font-size: 18px; margin: 20px 0 6px; }
        .meta { color: var(--muted); margin: 0 0 16px; }
        a { color: var(--leaf); }
        ul { padding-left: 22px; }
        li { margin: 4px 0; }
        hr { border: 0; border-top: 1px solid var(--line); margin: 40px 0 8px; }
        form { display: grid; gap: 12px; max-width: 420px; }
        label { font-weight: 600; }
        input { font: inherit; padding: 10px 12px; border: 1px solid #c4d1cb; border-radius: 12px; width: 100%; }
        button { font: inherit; font-weight: 700; padding: 12px; border: 0; border-radius: 12px; background: #cf4636; color: #fff; cursor: pointer; }
        button.primary { background: var(--brand); }
        .hint { color: var(--muted); font-size: 15px; margin: -6px 0 0; }
        .note { padding: 12px 16px; border-radius: 10px; margin: 16px 0; }
        .ok { background: #e6f4ea; color: #1e5e2c; }
        .error { background: #fdecea; color: #8a1c13; }
        footer { color: var(--muted); font-size: 15px; text-align: center; padding: 0 20px 32px; }
    </style>
</head>
<body>
<header><div class="wrap"><a href="{{ route('privacy') }}">VinBS Kids</a></div></header>
<main class="wrap">
    @yield('content')
</main>
<footer>
    VinBS · <a href="mailto:vinbsgroup@gmail.com">vinbsgroup@gmail.com</a> ·
    <a href="{{ route('privacy') }}">Chính sách quyền riêng tư</a> ·
    <a href="{{ route('delete-account') }}">Xoá tài khoản</a>
</footer>
</body>
</html>
