<?php

namespace Tests\Feature;

use App\Models\Child;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Laravel\Sanctum\PersonalAccessToken;
use Tests\TestCase;

class SupervisionTest extends TestCase
{
    use RefreshDatabase;

    private const REPORT = [
        'ready' => true, 'locked' => true, 'remaining_ms' => 0, 'played_ms' => 900000, 'locks' => 1,
        'apps' => [['label' => 'YouTube', 'ms' => 900000]],
        'results' => ['math' => [1, 0]],
        'questions' => [
            ['at' => 1797466000000, 'kind' => 'math', 'text' => '6 × 8 = ?', 'solution' => '6 × 8 = 48', 'given' => '48', 'correct' => true],
            ['at' => 1797466010000, 'kind' => 'readText', 'text' => '🦀 con cua', 'solution' => 'con cua', 'given' => null, 'correct' => null],
        ],
    ];

    /** Gọi API như một máy riêng biệt: không giữ lại người dùng của lần gọi trước. */
    private function api(string $method, string $path, array $data = [], ?string $token = null): TestResponse
    {
        $this->app['auth']->forgetGuards();

        return $this->json($method, "/api/$path", $data, $token ? ['Authorization' => "Bearer $token"] : []);
    }

    private function admin(string $email = 'me@example.com'): string
    {
        return $this->api('POST', 'register', ['email' => $email, 'password' => 'mat-khau-thu'])
            ->assertOk()->json('token');
    }

    private function child(string $admin): int
    {
        return $this->api('POST', 'children', ['name' => 'Bống', 'level' => 'grade2'], $admin)
            ->assertOk()->json('child.id');
    }

    private function link(string $admin, int $id): string
    {
        $code = $this->api('POST', "children/$id/code", [], $admin)->assertOk()->json('code');

        return $this->api('POST', 'device/link', ['code' => $code, 'platform' => 'android'])
            ->assertOk()->json('token');
    }

    public function test_chuc_nang_chi_bat_khi_tai_khoan_quan_tri_kich_hoat(): void
    {
        $admin = $this->admin();
        $id = $this->child($admin);
        $device = $this->link($admin, $id);

        $this->api('POST', 'device/sync', self::REPORT, $device)->assertOk()
            ->assertJsonPath('child.active', false)->assertJsonPath('child.level', 'grade2');

        $this->api('PATCH', "children/$id", ['active' => true, 'session_minutes' => 20], $admin)->assertOk();
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertOk()
            ->assertJsonPath('child.active', true)->assertJsonPath('child.session_minutes', 20);

        $this->api('PATCH', "children/$id", ['active' => false], $admin)->assertOk();
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.active', false);
    }

    public function test_may_cua_be_khong_tu_kich_hoat_duoc(): void
    {
        $admin = $this->admin();
        $id = $this->child($admin);
        $device = $this->link($admin, $id);

        $this->api('PATCH', "children/$id", ['active' => true], $device)->assertForbidden();
        $this->api('GET', 'children', [], $device)->assertForbidden();
        $this->api('POST', "children/$id/grant", [], $device)->assertForbidden();
        $this->api('POST', 'device/sync', self::REPORT + ['active' => true], $device)->assertOk();
        $this->assertFalse(Child::find($id)->active);
        $this->api('POST', 'device/sync', self::REPORT, $admin)->assertForbidden();
    }

    public function test_khong_dung_duoc_tai_khoan_con_cua_nguoi_khac(): void
    {
        $id = $this->child($this->admin());
        $other = $this->admin('nguoi-khac@example.com');

        $this->api('GET', 'children', [], $other)->assertOk()->assertJsonCount(0, 'children');
        $this->api('PATCH', "children/$id", ['active' => true], $other)->assertNotFound();
        $this->api('POST', "children/$id/code", [], $other)->assertNotFound();
        $this->api('POST', "children/$id/grant", [], $other)->assertNotFound();
        $this->api('DELETE', "children/$id", [], $other)->assertNotFound();
        $this->api('GET', 'children')->assertUnauthorized();
    }

    public function test_quan_tri_xem_duoc_gio_choi_va_cau_hoi(): void
    {
        $admin = $this->admin();
        $device = $this->link($admin, $this->child($admin));
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertOk();

        $this->api('GET', 'children', [], $admin)->assertOk()
            ->assertJson(['children' => [['report' => self::REPORT]]])
            ->assertJsonPath('children.0.platform', 'android')
            ->assertJsonMissingPath('children.0.link_code_hash');
    }

    public function test_may_vua_lien_ket_gui_bao_cao_rong(): void
    {
        $admin = $this->admin();
        $device = $this->link($admin, $this->child($admin));
        $this->api('POST', 'device/sync', [
            'ready' => false, 'locked' => false, 'locks' => 0, 'apps' => [], 'results' => [], 'questions' => [],
        ], $device)->assertOk();
    }

    public function test_ma_lien_ket_chi_dung_mot_lan_va_co_han(): void
    {
        $admin = $this->admin();
        $id = $this->child($admin);
        $code = $this->api('POST', "children/$id/code", [], $admin)->json('code');
        $typed = strtolower(str_replace('-', ' ', $code));

        $this->api('POST', 'device/link', ['code' => $typed, 'platform' => 'ios'])->assertOk();
        $this->api('POST', 'device/link', ['code' => $code, 'platform' => 'ios'])->assertUnprocessable();

        $code = $this->api('POST', "children/$id/code", [], $admin)->json('code');
        $this->travel(16)->minutes();
        $this->api('POST', 'device/link', ['code' => $code, 'platform' => 'ios'])->assertUnprocessable();
    }

    public function test_do_ma_lien_ket_thi_bi_chan(): void
    {
        for ($i = 0; $i < 10; $i++) {
            $this->api('POST', 'device/link', ['code' => "AAAA-AAA$i", 'platform' => 'ios'])->assertUnprocessable();
        }
        $this->api('POST', 'device/link', ['code' => 'AAAA-AAAB', 'platform' => 'ios'])->assertTooManyRequests();
    }

    public function test_lien_ket_may_moi_thi_may_cu_mat_lien_ket(): void
    {
        $admin = $this->admin();
        $id = $this->child($admin);
        $old = $this->link($admin, $id);
        $new = $this->link($admin, $id);

        $this->api('POST', 'device/sync', self::REPORT, $old)->assertUnauthorized()->assertJsonPath('code', 'unlinked');
        $this->api('POST', 'device/sync', self::REPORT, $new)->assertOk();
    }

    public function test_cho_choi_them(): void
    {
        $admin = $this->admin();
        $id = $this->child($admin);
        $device = $this->link($admin, $id);

        $this->api('POST', "children/$id/grant", [], $admin)->assertJsonPath('child.grants', 1);
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.grants', 1);
    }

    public function test_go_may_xoa_bao_cao(): void
    {
        $admin = $this->admin();
        $device = $this->link($admin, $this->child($admin));
        $this->api('POST', 'device/sync', self::REPORT, $device);

        $this->api('DELETE', 'device', [], $device)->assertNoContent();
        $this->api('GET', 'children', [], $admin)->assertJsonPath('children.0.linked_at', null)
            ->assertJsonPath('children.0.report', null);
    }

    public function test_cai_dat_sai_bi_tu_choi(): void
    {
        $admin = $this->admin();
        $id = $this->child($admin);
        foreach ([
            ['required_count' => 2], ['session_minutes' => 5], ['level' => 'grade9'], ['kinds' => []],
            ['kinds' => ['math', 'hack']], ['name' => ''],
        ] as $bad) {
            $this->api('PATCH', "children/$id", $bad, $admin)->assertUnprocessable();
        }
    }

    public function test_dang_nhap_va_dang_xuat(): void
    {
        $this->admin('Me@Example.com');
        $this->api('POST', 'register', ['email' => 'me@example.com', 'password' => 'mat-khau-thu'])
            ->assertUnprocessable()->assertJsonPath('message', 'Email này đã có tài khoản. Bố mẹ đăng nhập nhé.');
        $this->api('POST', 'register', ['email' => 'b@example.com', 'password' => 'ngan'])
            ->assertJsonPath('message', 'Mật khẩu cần ít nhất 8 ký tự.');
        $this->api('POST', 'login', ['email' => 'me@example.com', 'password' => 'sai-mat-khau'])
            ->assertUnprocessable()->assertJsonPath('message', 'Email hoặc mật khẩu chưa đúng.');

        $token = $this->api('POST', 'login', ['email' => 'ME@example.com', 'password' => 'mat-khau-thu'])
            ->assertOk()->json('token');
        $this->api('POST', 'logout', [], $token)->assertNoContent();
        $this->api('GET', 'children', [], $token)->assertUnauthorized();
    }

    public function test_xoa_tai_khoan_quan_tri_xoa_moi_du_lieu(): void
    {
        $admin = $this->admin();
        $device = $this->link($admin, $this->child($admin));

        $this->api('DELETE', 'account', ['password' => 'sai'], $admin)->assertUnprocessable();
        $this->api('DELETE', 'account', ['password' => 'mat-khau-thu'], $admin)->assertNoContent();
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertUnauthorized()->assertJsonPath('code', 'unlinked');
        $this->assertSame([0, 0, 0], [User::count(), Child::count(), PersonalAccessToken::count()]);
    }
}
