<?php

namespace Tests\Feature;

use App\Models\User;
use Illuminate\Auth\Notifications\ResetPassword;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Facades\Hash;
use Illuminate\Support\Facades\Notification;
use Illuminate\Support\Facades\Password;
use RuntimeException;
use Tests\TestCase;

class PasswordResetTest extends TestCase
{
    use RefreshDatabase;

    private function parent(): User
    {
        return User::create(['email' => 'me@example.com', 'password' => 'mat-khau-cu']);
    }

    public function test_ung_dung_xin_gui_thu_dat_lai_mat_khau(): void
    {
        Notification::fake();
        $user = $this->parent();

        // Email gõ hoa và có khoảng trắng vẫn khớp, như khi đăng nhập.
        $this->postJson('/api/forgot-password', ['email' => ' Me@Example.com '])
            ->assertOk()
            ->assertJsonPath('message', fn (string $message) => str_contains($message, 'Thư rác'));

        Notification::assertSentTo($user, ResetPassword::class, function (ResetPassword $notification) use ($user) {
            $mail = $notification->toMail($user);

            return $mail->subject === 'Đặt lại mật khẩu Quản Lý Bé'
                && $mail->actionUrl === url("/dat-lai-mat-khau/{$notification->token}?email=me%40example.com");
        });
    }

    public function test_email_chua_dang_ky_cung_tra_loi_nhu_vay(): void
    {
        Notification::fake();
        $this->parent();
        $known = $this->postJson('/api/forgot-password', ['email' => 'me@example.com'])->json('message');

        // Không ai dò được email nào đã đăng ký.
        $this->postJson('/api/forgot-password', ['email' => 'nguoi-la@example.com'])
            ->assertOk()
            ->assertJsonPath('message', $known);
        Notification::assertSentTimes(ResetPassword::class, 1);
    }

    public function test_email_sai_dang_thi_bao_loi(): void
    {
        $this->postJson('/api/forgot-password', ['email' => 'khong-phai-email'])->assertUnprocessable();
    }

    public function test_khong_gui_duoc_thu_thi_bao_cho_ung_dung(): void
    {
        Password::shouldReceive('sendResetLink')->andThrow(new RuntimeException('Máy chủ thư không trả lời'));

        $this->postJson('/api/forgot-password', ['email' => 'me@example.com'])
            ->assertStatus(503)
            ->assertJsonPath('message', 'Chưa gửi được thư. Thử lại sau ít phút nhé.');
    }

    public function test_dat_mat_khau_moi_tu_duong_dan_trong_thu(): void
    {
        $user = $this->parent();
        $user->createToken('admin', ['admin']);
        $token = Password::createToken($user);

        $this->get("/dat-lai-mat-khau/$token?email=me%40example.com")
            ->assertOk()
            ->assertSee('value="'.$token.'"', false)
            ->assertSee('value="me@example.com"', false);

        $this->followingRedirects()
            ->post('/dat-lai-mat-khau', [
                'token' => $token,
                'email' => 'me@example.com',
                'password' => 'mat-khau-moi',
                'password_confirmation' => 'mat-khau-moi',
            ])
            ->assertOk()
            ->assertSee('Đã đặt mật khẩu mới.');

        $user->refresh();
        $this->assertTrue(Hash::check('mat-khau-moi', $user->password));
        // Máy nào đang đăng nhập bằng mật khẩu cũ đều phải đăng nhập lại.
        $this->assertSame(0, $user->tokens()->count());
        $this->postJson('/api/login', ['email' => 'me@example.com', 'password' => 'mat-khau-moi'])->assertOk();

        // Đường dẫn chỉ dùng được một lần.
        $this->from("/dat-lai-mat-khau/$token")
            ->post('/dat-lai-mat-khau', [
                'token' => $token,
                'email' => 'me@example.com',
                'password' => 'mat-khau-khac',
                'password_confirmation' => 'mat-khau-khac',
            ])
            ->assertSessionHasErrors('email');
    }

    public function test_ma_sai_thi_khong_doi_mat_khau(): void
    {
        $user = $this->parent();

        $this->from('/dat-lai-mat-khau/sai')
            ->post('/dat-lai-mat-khau', [
                'token' => 'sai',
                'email' => 'me@example.com',
                'password' => 'mat-khau-moi',
                'password_confirmation' => 'mat-khau-moi',
            ])
            ->assertRedirect('/dat-lai-mat-khau/sai')
            ->assertSessionHasErrors('email');
        $this->assertTrue(Hash::check('mat-khau-cu', $user->refresh()->password));
    }

    public function test_hai_lan_nhap_khac_nhau_thi_bao_loi(): void
    {
        $user = $this->parent();

        $this->post('/dat-lai-mat-khau', [
            'token' => Password::createToken($user),
            'email' => 'me@example.com',
            'password' => 'mat-khau-moi',
            'password_confirmation' => 'mat-khau-moi-khac',
        ])->assertSessionHasErrors(['password' => 'Hai lần nhập mật khẩu chưa giống nhau.']);
    }

    public function test_trang_quen_mat_khau_tren_web(): void
    {
        Notification::fake();
        $user = $this->parent();

        $this->get('/quen-mat-khau')->assertOk()->assertSee('Quên mật khẩu Quản Lý Bé');
        $this->followingRedirects()
            ->from('/quen-mat-khau')
            ->post('/quen-mat-khau', ['email' => 'me@example.com'])
            ->assertOk()
            ->assertSee('thư đặt lại mật khẩu vừa được gửi tới');
        Notification::assertSentTo($user, ResetPassword::class);

        $this->get('/xoa-tai-khoan')->assertSee(route('password.request'));
    }

    public function test_thu_viet_bang_tieng_viet(): void
    {
        $html = (string) (new ResetPassword('abc'))->toMail($this->parent())->render();

        $this->assertStringContainsString('Chào bố mẹ,', $html);
        $this->assertStringContainsString('Đặt mật khẩu mới', $html);
        $this->assertStringContainsString('Nếu không bấm được nút', $html);
        $this->assertStringContainsString('Bảo lưu mọi quyền.', $html);
        $this->assertStringNotContainsString('Regards', $html);
    }
}
