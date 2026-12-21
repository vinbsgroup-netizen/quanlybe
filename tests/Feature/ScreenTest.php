<?php

namespace Tests\Feature;

use App\Models\Device;
use App\Models\Screenshot;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

/** Bố mẹ xem màn hình một máy của bé, và báo cáo về bộ lọc web. */
class ScreenTest extends TestCase
{
    use RefreshDatabase;

    private const REPORT = [
        'ready' => true, 'locked' => false, 'remaining_ms' => 60000, 'played_ms' => 0, 'locks' => 0,
        'apps' => [], 'results' => [], 'questions' => [],
    ];

    private function api(string $method, string $path, array $data = [], ?string $token = null): TestResponse
    {
        $this->app['auth']->forgetGuards();

        return $this->json($method, "/api/$path", $data, $token ? ['Authorization' => "Bearer $token"] : []);
    }

    /** @return array{string, int, int, string} token quản trị, mã bé, mã máy, token máy */
    private function linked(string $email = 'me@example.com'): array
    {
        $admin = $this->api('POST', 'register', ['email' => $email, 'password' => 'mat-khau-thu'])->json('token');
        $id = $this->api('POST', 'children', ['name' => 'Bống', 'level' => 'grade1'], $admin)->json('child.id');
        $code = $this->api('POST', "children/$id/code", [], $admin)->json('code');
        $device = $this->api('POST', 'device/link', ['code' => $code, 'platform' => 'android'])->json('token');
        $deviceId = $this->api('GET', 'children', [], $admin)->json('children.0.devices.0.id');

        return [$admin, $id, $deviceId, $device];
    }

    private static function jpeg(string $marker = 'a'): string
    {
        return base64_encode("\xFF\xD8\xFF\xE0".str_repeat($marker, 100));
    }

    public function test_may_cua_be_chi_gui_anh_khi_bo_me_dang_xem(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();

        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.watch', false);
        $this->api('POST', 'device/screen', ['image' => self::jpeg()], $device)->assertOk()->assertJson(['watch' => false]);
        $this->assertSame(0, Screenshot::count());

        $this->api('POST', "devices/$deviceId/screen", [], $admin)->assertOk()->assertJson(['screen' => null]);
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.watch', true);
        $this->api('POST', 'device/screen', ['image' => self::jpeg(), 'app' => 'YouTube'], $device)
            ->assertOk()->assertJson(['watch' => true]);

        $screen = $this->api('POST', "devices/$deviceId/screen", [], $admin)->assertOk()->json('screen');
        $this->assertSame([self::jpeg(), 'YouTube'], [$screen['image'], $screen['app']]);

        // Ảnh này bố mẹ đã có thì không gửi lại.
        $this->api('POST', "devices/$deviceId/screen", ['after' => $screen['taken_at']], $admin)
            ->assertJsonPath('screen.taken_at', $screen['taken_at'])->assertJsonMissingPath('screen.image');

        $this->travel(5)->seconds();
        $this->api('POST', 'device/screen', ['image' => self::jpeg('b')], $device)->assertOk();
        $this->api('POST', "devices/$deviceId/screen", ['after' => $screen['taken_at']], $admin)
            ->assertJsonPath('screen.image', self::jpeg('b'))->assertJsonPath('screen.app', null);
        $this->assertSame(1, Screenshot::count());
    }

    public function test_dong_trang_thi_thoi_xem_va_xoa_anh(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/screen", [], $admin);
        $this->api('POST', 'device/screen', ['image' => self::jpeg()], $device)->assertJson(['watch' => true]);

        $this->api('DELETE', "devices/$deviceId/screen", [], $admin)->assertNoContent();
        $this->assertSame(0, Screenshot::count());
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.watch', false);
        $this->api('POST', 'device/screen', ['image' => self::jpeg()], $device)->assertJson(['watch' => false]);
    }

    public function test_bo_me_roi_trang_khong_bao_thi_het_xem_sau_it_giay(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/screen", [], $admin);

        $this->travel(31)->seconds();
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.watch', false);
        $this->api('POST', 'device/screen', ['image' => self::jpeg()], $device)->assertJson(['watch' => false]);
    }

    public function test_anh_cu_tu_xoa(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/screen", [], $admin);
        $this->api('POST', 'device/screen', ['image' => self::jpeg()], $device);

        $this->travel(Screenshot::KEEP_MINUTES + 1)->minutes();
        // Bất kỳ máy nào đồng bộ cũng dọn ảnh cũ, kể cả khi bố mẹ không quay lại.
        [, , , $other] = $this->linked('nguoi-khac@example.com');
        $this->api('POST', 'device/sync', self::REPORT, $other)->assertOk();
        $this->assertSame(0, Screenshot::count());
    }

    public function test_khong_xem_duoc_man_hinh_cua_be_nha_khac(): void
    {
        [, , $deviceId, $device] = $this->linked();
        [$other, , $otherDeviceId] = $this->linked('nguoi-khac@example.com');

        $this->api('POST', "devices/$deviceId/screen", [], $other)->assertNotFound();
        $this->api('DELETE', "devices/$deviceId/screen", [], $other)->assertNotFound();
        $this->api('POST', "devices/$deviceId/screen", [], $device)->assertForbidden();
        $this->api('POST', 'device/screen', ['image' => self::jpeg()], $other)->assertForbidden();
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.watch', false);
        $this->assertNotSame($deviceId, $otherDeviceId);
    }

    public function test_anh_sai_bi_tu_choi(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/screen", [], $admin);

        foreach ([base64_encode('<?php echo 1;'), 'khong-phai-base64!', ''] as $bad) {
            $this->api('POST', 'device/screen', ['image' => $bad], $device)->assertUnprocessable();
        }
        $this->api('POST', 'device/screen', ['image' => str_repeat('A', Screenshot::MAX_BASE64 + 4)], $device)
            ->assertUnprocessable();
        $this->assertSame(0, Screenshot::count());
    }

    public function test_go_may_hoac_xoa_be_thi_xoa_anh(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/screen", [], $admin);
        $this->api('POST', 'device/screen', ['image' => self::jpeg()], $device);
        $this->api('DELETE', 'device', [], $device)->assertNoContent();
        $this->assertSame(0, Screenshot::count());

        [$admin, $id, $deviceId, $device] = $this->linked('nguoi-khac@example.com');
        $this->api('POST', "devices/$deviceId/screen", [], $admin);
        $this->api('POST', 'device/screen', ['image' => self::jpeg()], $device);
        $this->api('DELETE', "children/$id", [], $admin)->assertNoContent();
        $this->assertSame(0, Screenshot::count());
    }

    public function test_bao_cao_quyen_xem_man_hinh_va_bo_loc_web(): void
    {
        [$admin, , , $device] = $this->linked();
        $this->api('POST', 'device/sync', self::REPORT + ['screen' => true, 'web_filter' => false], $device)->assertOk();

        $this->api('GET', 'children', [], $admin)
            ->assertJsonPath('children.0.devices.0.report.screen', true)
            ->assertJsonPath('children.0.devices.0.report.web_filter', false);
    }
}
