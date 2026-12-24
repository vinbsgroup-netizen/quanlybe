<?php

namespace Tests\Feature;

use App\Models\Child;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PublicPagesTest extends TestCase
{
    use RefreshDatabase;

    private function parentWithChild(): User
    {
        $user = User::create(['email' => 'me@example.com', 'password' => 'mat-khau-thu']);
        $user->children()->create(['name' => 'Bống', 'session_minutes' => 15, 'required_count' => 3,
            'level' => 'grade1', 'kinds' => Child::KINDS]);

        return $user;
    }

    public function test_trang_chinh_sach_quyen_rieng_tu(): void
    {
        $this->get('/chinh-sach-quyen-rieng-tu')->assertOk()
            ->assertSee('Chính sách quyền riêng tư của VinBS Kids')
            ->assertSee('VinBS Kids Privacy Policy')
            ->assertSee('vinbsgroup@gmail.com')
            ->assertSee(route('delete-account'));
    }

    public function test_trang_xoa_tai_khoan_co_bieu_mau(): void
    {
        $this->get('/xoa-tai-khoan')->assertOk()
            ->assertSee('Xoá tài khoản VinBS Kids')
            ->assertSee('name="password"', false);
    }

    public function test_sai_mat_khau_thi_khong_xoa(): void
    {
        $user = $this->parentWithChild();

        $this->from('/xoa-tai-khoan')->post('/xoa-tai-khoan', ['email' => 'me@example.com', 'password' => 'sai'])
            ->assertRedirect('/xoa-tai-khoan')
            ->assertSessionHasErrors(['email' => 'Email hoặc mật khẩu chưa đúng.']);
        $this->assertModelExists($user);
        $this->assertSame(1, Child::count());
    }

    public function test_xoa_tai_khoan_cung_cac_be_tu_trang_web(): void
    {
        $user = $this->parentWithChild();
        $user->createToken('admin', ['admin']);

        // Email gõ hoa và có khoảng trắng vẫn khớp, như khi đăng nhập trong ứng dụng.
        $this->followingRedirects()
            ->post('/xoa-tai-khoan', ['email' => ' Me@Example.com ', 'password' => 'mat-khau-thu'])
            ->assertOk()
            ->assertSee('Đã xoá tài khoản cùng mọi dữ liệu của các bé.');
        $this->assertModelMissing($user);
        $this->assertSame(0, Child::count());
        $this->assertDatabaseEmpty('personal_access_tokens');
    }
}
