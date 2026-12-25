@extends('layouts.page')

@section('title', 'Chính sách quyền riêng tư')

@section('content')
<h1>Chính sách quyền riêng tư của VinBS Kids</h1>
<p class="meta">Có hiệu lực từ ngày 24/12/2026. <a href="#english">English version below.</a></p>

<p>VinBS Kids là ứng dụng của VinBS giúp bố mẹ giới hạn thời gian bé chơi game và xem video. Hết giờ, bé
    làm vài bài tập nhỏ (đọc số, đọc chữ, làm phép tính) để được chơi tiếp. Trang này nói rõ ứng dụng thu thập
    dữ liệu gì, dùng vào việc gì, và cách xoá dữ liệu.</p>

<h2>Tóm tắt</h2>
<ul>
    <li>Không quảng cáo, không bán dữ liệu, không dùng công cụ phân tích hay theo dõi của bên thứ ba.</li>
    <li>Máy chủ chỉ giữ báo cáo mới nhất trong ngày của mỗi bé, không lưu lịch sử.</li>
    <li>Ứng dụng không ghi âm. Giọng đọc của bé do bộ nhận giọng nói của điện thoại xử lý; ứng dụng chỉ nhận lại chữ.</li>
    <li>Bố mẹ có thể xem màn hình máy Android của bé. Ảnh chỉ được chụp khi bố mẹ đang mở trang “Xem màn hình”,
        máy của bé hiện thông báo trong lúc đó, và ảnh bị xoá khi bố mẹ đóng trang, chậm nhất sau 5 phút.</li>
    <li>Bố mẹ có thể xem vị trí máy Android của bé. Vị trí chỉ được gửi khi bố mẹ đang mở trang “Vị trí”, máy
        của bé hiện thông báo trong lúc đó.</li>
    <li>Bố mẹ xoá được toàn bộ dữ liệu bất cứ lúc nào, trong ứng dụng hoặc tại trang
        <a href="{{ route('delete-account') }}">Xoá tài khoản</a>.</li>
</ul>

<h2>Dữ liệu được gửi lên máy chủ</h2>
<h3>Tài khoản của bố mẹ</h3>
<ul>
    <li>Email và mật khẩu. Mật khẩu chỉ lưu dạng băm, không ai đọc được. Email chỉ dùng để đăng nhập và để gửi
        thư đặt lại mật khẩu khi bố mẹ yêu cầu. Chúng tôi không gửi email quảng cáo.</li>
    <li>Nếu bố mẹ chọn "Tiếp tục với Google": email và mã tài khoản Google, do Google gửi sau khi bố mẹ đồng ý.
        Chúng tôi không nhận mật khẩu Google, không xin tên, ảnh hay dữ liệu nào khác của tài khoản Google. Tài
        khoản tạo bằng Google không có mật khẩu cho tới khi bố mẹ đặt qua "Quên mật khẩu".</li>
</ul>
<h3>Tài khoản con, do bố mẹ tạo</h3>
<ul>
    <li>Tên của bé do bố mẹ nhập. Bố mẹ có thể dùng tên ở nhà hoặc biệt danh.</li>
    <li>Cài đặt: số phút mỗi lượt chơi, số bài phải làm, trình độ, dạng bài.</li>
    <li>Máy của bé là Android hay iPhone, thời điểm liên kết và thời điểm đồng bộ gần nhất.</li>
</ul>
<h3>Báo cáo từ máy của bé</h3>
<p>Chỉ gửi sau khi bố mẹ đã liên kết máy của bé. Mỗi lần đồng bộ ghi đè lên báo cáo trước:</p>
<ul>
    <li>các quyền cần thiết đã được cấp chưa, máy đang khoá hay không;</li>
    <li>thời gian đã chơi và còn lại trong ngày, số lần hết giờ;</li>
    <li>tên và số phút của tối đa 8 ứng dụng bị tính giờ mà bé dùng trong ngày;</li>
    <li>số câu đúng, sai theo từng dạng bài, và tối đa 30 câu hỏi gần nhất kèm đáp án, câu trả lời của bé, đúng
        hay sai. Với bài đọc, câu trả lời là chữ do bộ nhận giọng nói chuyển ra, không phải âm thanh;</li>
    <li>máy đã bật quyền cho bố mẹ xem màn hình chưa, có đang dùng bộ lọc chặn web người lớn không, và máy đã
        cấp quyền vị trí chưa. Chỉ gửi có hay không, không gửi trang web nào bé đã mở.</li>
</ul>
<h3>Vị trí máy của bé (Android)</h3>
<p>Chỉ khi bố mẹ đã bật quyền vị trí trên máy của bé và đang mở trang “Vị trí” trên máy của bố mẹ: máy của bé
    lấy vị trí (kinh độ, vĩ độ, sai số) khoảng vài giây một lần — kể cả khi màn hình tắt — và gửi lên máy chủ.
    Máy chủ chỉ giữ vị trí mới nhất. Trong lúc bố mẹ xem, thông báo trên máy của bé ghi “Bố mẹ đang xem vị trí
    máy này”. Vị trí chỉ để bố mẹ xem bé đang ở đâu, không dùng vào việc gì khác và không lưu lịch sử đường đi.</p>
<h3>Ảnh màn hình máy của bé (Android)</h3>
<p>Chỉ khi bố mẹ đã bật “Cho bố mẹ xem màn hình” trên máy của bé và đang mở trang “Xem màn hình” trên máy của
    bố mẹ: máy của bé chụp toàn bộ màn hình khoảng 4 giây một lần, kèm tên ứng dụng đang mở, và gửi lên máy chủ.
    Ảnh có thể chứa bất cứ thứ gì đang hiện trên màn hình. Máy chủ chỉ giữ ảnh mới nhất và xoá khi bố mẹ đóng
    trang, chậm nhất sau 5 phút. Trong lúc bố mẹ xem, thông báo trên máy của bé ghi “Bố mẹ đang xem màn hình máy
    này”. Ảnh chỉ để bố mẹ xem, không dùng vào việc gì khác.</p>
<h3>Nhật ký máy chủ</h3>
<p>Máy chủ và nhà cung cấp hosting có thể ghi địa chỉ IP và thời điểm truy cập trong thời gian ngắn, để chống
    dò mật khẩu và giữ hệ thống an toàn.</p>

<h2>Dữ liệu chỉ nằm trên điện thoại</h2>
<ul>
    <li>Danh sách ứng dụng đã cài trên máy của bé, để bố mẹ chọn ứng dụng nào bị tính giờ (Android).</li>
    <li>Ứng dụng nào đang mở và mở bao lâu, để tính giờ chơi (Android). Chỉ tổng thời gian của các ứng dụng bị
        tính giờ, và tên ứng dụng đang mở lúc bố mẹ xem màn hình, được gửi lên, như ở trên.</li>
    <li>Mã PIN của bố mẹ trên máy của bé (lưu dạng băm) và mã khôi phục.</li>
</ul>
<p>Trên iPhone, ứng dụng dùng Screen Time của Apple: hệ điều hành tự đếm giờ, ứng dụng không biết bé mở ứng
    dụng nào và không đọc được danh sách ứng dụng.</p>

<h2>Các quyền trên máy của bé (Android)</h2>
<ul>
    <li><strong>Truy cập dữ liệu sử dụng:</strong> biết ứng dụng nào đang mở để tính giờ chơi.</li>
    <li><strong>Hiển thị trên ứng dụng khác:</strong> hiện màn che khi hết giờ.</li>
    <li><strong>Quản trị thiết bị:</strong> để bé không tự gỡ ứng dụng. Ứng dụng không dùng quyền này vào việc gì khác.</li>
    <li><strong>Hỗ trợ tiếp cận (không bắt buộc):</strong> chỉ để chụp màn hình khi bố mẹ đang xem, như ở trên.
        Ứng dụng không dùng quyền này để đọc nội dung, điều khiển máy hay việc gì khác.</li>
    <li><strong>Vị trí, kể cả khi chạy nền (không bắt buộc):</strong> để bố mẹ xem bé đang ở đâu, chỉ khi bố mẹ
        đang mở trang “Vị trí”. Chọn “Cho phép mọi lúc” thì xem được cả khi màn hình máy của bé đang tắt.</li>
    <li><strong>Trạng thái mạng:</strong> xem DNS riêng tư của máy có đang là bộ lọc chặn web người lớn không.</li>
    <li><strong>Micro:</strong> nghe bé đọc trong bài đọc số, đọc chữ, chỉ khi bé đang làm bài đó.</li>
    <li><strong>Thông báo, chạy nền:</strong> hiện thông báo thường trực cho biết máy đang được giám sát.</li>
</ul>

<h2>Chặn web người lớn</h2>
<p>Trên Android, bố mẹ có thể đặt DNS riêng tư của máy của bé thành bộ lọc miễn phí của CleanBrowsing. Khi đó,
    tên các trang web máy của bé mở được gửi tới CleanBrowsing để lọc, theo chính sách quyền riêng tư của
    CleanBrowsing. VinBS Kids không nhận và không lưu các trang bé mở, chỉ báo cho bố mẹ bộ lọc có đang bật không.
    Trên iPhone, ứng dụng bật bộ lọc web người lớn có sẵn của Apple, chạy ngay trên máy.</p>

<h2>Cách dùng dữ liệu</h2>
<p>Dữ liệu chỉ dùng để ứng dụng hoạt động: đăng nhập, chuyển cài đặt từ máy của bố mẹ sang máy của bé, và cho
    bố mẹ xem báo cáo. Chúng tôi không dùng dữ liệu để quảng cáo hay lập hồ sơ người dùng, không bán và không
    cho thuê.</p>

<h2>Chia sẻ dữ liệu</h2>
<p>Chúng tôi không chia sẻ dữ liệu với ai, trừ:</p>
<ul>
    <li>nhà cung cấp hosting nơi đặt máy chủ quanlybe.vi-sos.com, chỉ để lưu trữ;</li>
    <li>CleanBrowsing, nếu bố mẹ chọn dùng bộ lọc web như ở trên;</li>
    <li>Google, khi bố mẹ chọn đăng nhập bằng Google: Google biết bố mẹ đã đăng nhập vào VinBS Kids, theo chính
        sách quyền riêng tư của Google;</li>
    <li>dịch vụ gửi thư Resend, chỉ để chuyển thư đặt lại mật khẩu khi bố mẹ bấm "Quên mật khẩu": dịch vụ này
        nhận email người nhận và nội dung thư;</li>
    <li>bộ nhận giọng nói của điện thoại (của Google trên Android, của Apple trên iPhone) khi bé làm bài đọc.
        Dịch vụ này có thể gửi giọng nói lên máy chủ của Google hoặc Apple để nhận dạng, theo chính sách quyền
        riêng tư của họ;</li>
    <li>cơ quan nhà nước khi pháp luật yêu cầu.</li>
</ul>

<h2>Trẻ em</h2>
<p>Bé dùng ứng dụng trên máy của mình để làm bài. Tài khoản con do bố mẹ tạo và quản lý; ứng dụng không hỏi
    bé bất kỳ thông tin cá nhân nào. Bố mẹ quyết định việc liên kết máy của bé, và xem, sửa, xoá được mọi dữ
    liệu của bé. Khi tạo tài khoản con và liên kết máy của bé, bố mẹ đồng ý để ứng dụng thu thập những dữ liệu
    nêu trên.</p>

<h2>Bảo mật</h2>
<ul>
    <li>Mọi kết nối tới máy chủ dùng HTTPS.</li>
    <li>Mật khẩu, mã PIN và mã liên kết chỉ lưu dạng băm. Mã liên kết dùng một lần, hết hạn sau 15 phút.</li>
    <li>Mỗi mã liên kết chỉ dùng cho một máy; một bé có thể liên kết nhiều máy, mỗi máy một mã riêng.</li>
</ul>

<h2>Lưu giữ và xoá dữ liệu</h2>
<ul>
    <li>Dữ liệu được giữ cho tới khi bố mẹ xoá.</li>
    <li>Xoá một tài khoản con: tên, cài đặt và báo cáo của bé đó bị xoá, máy của bé thôi bị giám sát.</li>
    <li>Xoá tài khoản bố mẹ: mọi dữ liệu của bố mẹ và các bé bị xoá ngay. Xem ba cách xoá tại trang
        <a href="{{ route('delete-account') }}">Xoá tài khoản</a>.</li>
    <li>Gỡ ứng dụng thì dữ liệu lưu trên điện thoại cũng mất.</li>
</ul>

<h2>Thay đổi chính sách</h2>
<p>Khi chính sách thay đổi, chúng tôi cập nhật trang này và ngày hiệu lực ở đầu trang.</p>

<h2>Liên hệ</h2>
<p>VinBS, email <a href="mailto:vinbsgroup@gmail.com">vinbsgroup@gmail.com</a>.</p>

<hr>
<h1 id="english">VinBS Kids Privacy Policy</h1>
<p class="meta">Effective 24 December 2026.</p>

<p>VinBS Kids is an app by VinBS that helps parents limit the time a child spends on games and
    videos. When time is up, the child completes a few short exercises (reading numbers, reading words, simple
    maths) to keep playing. This policy explains what data the app collects, how it is used, and how to delete it.</p>

<h2>Summary</h2>
<ul>
    <li>No ads, no sale of data, no third-party analytics or tracking.</li>
    <li>The server keeps only each child's latest report for the current day, with no history.</li>
    <li>The app does not record audio. Speech is handled by the phone's speech recognition service; the app
        receives text only.</li>
    <li>Parents can view the screen of the child's Android device. Screenshots are taken only while the parent
        has the “View screen” page open, the child's device shows a notice meanwhile, and screenshots are deleted
        when the parent closes the page, at the latest after 5 minutes.</li>
    <li>Parents can view the location of the child's Android device. Location is sent only while the parent has
        the “Location” page open, and the child's device shows a notice meanwhile.</li>
    <li>Parents can delete all data at any time, in the app or on the
        <a href="{{ route('delete-account') }}">account deletion page</a>.</li>
</ul>

<h2>Data sent to our server</h2>
<ul>
    <li><strong>Parent account:</strong> email and password (stored only as a hash). The email is used only to
        sign in and, when the parent asks, to send a password-reset link. We send no marketing email. If the
        parent chooses "Tiếp tục với Google" (Continue with Google), Google sends us the account's email and Google
        account ID after the parent agrees; we never receive the Google password and do not request the name,
        photo or any other Google data.</li>
    <li><strong>Child profile, created by the parent:</strong> the child's name as entered by the parent (a
        nickname is fine), settings (minutes per session, number of exercises, level, exercise types), whether the
        child's device is Android or iPhone, when it was linked and when it last synced.</li>
    <li><strong>Report from the child's device</strong>, only after the parent links it, overwritten at every sync:
        whether required permissions are granted and whether the device is locked; time played and remaining
        today and the number of lock-outs; names and minutes of up to 8 time-limited apps used today; correct and
        wrong counts per exercise type, and up to 30 recent questions with the expected answer, the child's answer
        and whether it was correct. For reading exercises the answer is the recognised text, not audio. It also
        says whether screen viewing is enabled, whether an adult-content web filter is on, and whether location
        permission is granted (yes or no only; no websites visited are sent).</li>
    <li><strong>Location of the child's device (Android):</strong> only when the parent has granted location
        permission on the child's device and has the “Location” page open on their own phone. The child's device
        then gets its location (latitude, longitude, accuracy) every few seconds — including when the screen is
        off — and sends it to our server, which keeps only the latest point. Meanwhile the child's device shows
        the notice “Bố mẹ đang xem vị trí máy này” (a parent is viewing this location). Location is used only to
        let the parent see where the child is; no location history or route is stored.</li>
    <li><strong>Screenshots of the child's device (Android):</strong> only when the parent has turned on “Cho bố
        mẹ xem màn hình” (let parents view the screen) on the child's device and has the “View screen” page open on
        their own phone. The child's device then captures the whole screen about every 4 seconds, with the name
        of the app in use, and sends it to our server. A screenshot may contain anything shown on the screen. The
        server keeps only the latest one and deletes it when the parent closes the page, at the latest after 5
        minutes. Meanwhile the child's device shows the notice “Bố mẹ đang xem màn hình máy này” (a parent is
        viewing this screen). Screenshots are used for nothing else.</li>
    <li><strong>Server logs:</strong> our server and hosting provider may briefly log IP addresses and access times
        to prevent password guessing and keep the system secure.</li>
</ul>

<h2>Data that stays on the phone</h2>
<p>On Android: the list of installed apps on the child's device (so the parent can choose which apps are time-limited),
    which app is in the foreground and for how long (to count play time; only totals for time-limited apps, and the app in use
    while the parent views the screen, are sent, as above), and the parent's PIN (hashed) and recovery code. On iPhone the app uses Apple's Screen Time:
    the system counts the time, and the app cannot see which apps the child opens.</p>

<h2>Permissions on the child's Android device</h2>
<ul>
    <li><strong>Usage access:</strong> to know which app is open and count play time.</li>
    <li><strong>Display over other apps:</strong> to show the lock screen when time is up.</li>
    <li><strong>Device admin:</strong> so the child cannot uninstall the app. It is used for nothing else.</li>
    <li><strong>Accessibility (optional):</strong> only to capture the screen while the parent is viewing it, as
        above. The app does not use it to read content, control the device or anything else.</li>
    <li><strong>Location, including in the background (optional):</strong> to let the parent see where the child
        is, only while the parent has the “Location” page open. “Allow all the time” also covers when the child's
        screen is off.</li>
    <li><strong>Network state:</strong> to check whether the device's Private DNS is an adult-content filter.</li>
    <li><strong>Microphone:</strong> to listen while the child reads aloud, only during reading exercises.</li>
    <li><strong>Notifications and foreground service:</strong> to show a persistent notice that the device is supervised.</li>
</ul>

<h2>Adult-content web filter</h2>
<p>On Android, the parent can set the child's Private DNS to CleanBrowsing's free family filter. The names of
    websites the child's device opens are then sent to CleanBrowsing for filtering, under CleanBrowsing's privacy
    policy. VinBS Kids does not receive or store the websites the child visits; it only tells the parent whether
    the filter is on. On iPhone, the app turns on Apple's built-in adult-content filter, which runs on the device.</p>

<h2>How we use and share data</h2>
<p>Data is used only to run the app: signing in, sending settings from the parent's phone to the child's device,
    and showing reports to the parent. We do not use it for advertising or profiling, and we do not sell or rent
    it. We share data only with our hosting provider (storage of quanlybe.vi-sos.com), with CleanBrowsing if the
    parent chooses its web filter as above, with our email delivery provider Resend only to deliver
    password-reset emails the parent asks for, with Google when the parent signs in with Google, with the phone's speech
    recognition service (Google on Android, Apple on iPhone), which may process speech on its servers under its
    own privacy policy, and with authorities when required by law.</p>

<h2>Children</h2>
<p>The child uses the app on their own device to do exercises. Child profiles are created and managed by the
    parent; the app never asks the child for personal information. The parent decides whether to link the
    child's device and can view, edit and delete all of the child's data. By creating a child profile and
    linking the child's device, the parent consents to the collection described above.</p>

<h2>Security, retention and deletion</h2>
<p>All connections use HTTPS. Passwords, PINs and link codes are stored only as hashes; link codes are single-use
    and expire after 15 minutes. Data is kept until the parent deletes it. Deleting a child profile removes that
    child's name, settings and report. Deleting the parent account immediately removes all data of the parent and
    their children; see the <a href="{{ route('delete-account') }}">account deletion page</a>. Uninstalling the
    app removes the data stored on the phone.</p>

<h2>Changes and contact</h2>
<p>If this policy changes, we will update this page and its effective date. Contact: VinBS,
    <a href="mailto:vinbsgroup@gmail.com">vinbsgroup@gmail.com</a>.</p>
@endsection
