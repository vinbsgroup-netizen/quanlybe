<?php

namespace Tests\Feature;

use App\Models\Device;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Testing\TestResponse;
use Tests\TestCase;

/** Bố mẹ xem vị trí một máy của bé. */
class LocationTest extends TestCase
{
    use RefreshDatabase;

    private const REPORT = [
        'ready' => true, 'locked' => false, 'remaining_ms' => 60000, 'played_ms' => 0, 'locks' => 0,
        'apps' => [], 'results' => [], 'questions' => [],
    ];

    private const FIX = ['lat' => 21.0278, 'lng' => 105.8342, 'accuracy' => 18.5];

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

    public function test_may_cua_be_chi_gui_vi_tri_khi_bo_me_dang_xem(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();

        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.locate', false);
        $this->api('POST', 'device/location', self::FIX, $device)->assertOk()->assertJson(['locate' => false]);
        $this->assertNull(Device::find($deviceId)->location());

        $this->api('POST', "devices/$deviceId/locate", [], $admin)->assertOk()->assertJson(['location' => null]);
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.locate', true);
        $this->api('POST', 'device/location', self::FIX, $device)->assertOk()->assertJson(['locate' => true]);

        $location = $this->api('POST', "devices/$deviceId/locate", [], $admin)->assertOk()->json('location');
        $this->assertSame(21.0278, $location['lat']);
        $this->assertSame(105.8342, $location['lng']);
        $this->assertSame(18.5, $location['accuracy']);
        $this->assertIsInt($location['at']);
    }

    public function test_dong_trang_thi_thoi_gui_nhung_giu_vi_tri_cu(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/locate", [], $admin);
        $this->api('POST', 'device/location', self::FIX, $device)->assertJson(['locate' => true]);

        $this->api('DELETE', "devices/$deviceId/locate", [], $admin)->assertNoContent();
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.locate', false);
        $this->api('POST', 'device/location', self::FIX, $device)->assertJson(['locate' => false]);
        // Vị trí cũ vẫn xem lại được.
        $this->api('GET', 'children', [], $admin)->assertJsonPath('children.0.devices.0.location.lat', 21.0278);
    }

    public function test_bo_me_roi_trang_khong_bao_thi_het_xem_sau_it_giay(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/locate", [], $admin);

        $this->travel(Device::WATCH_SECONDS + 1)->seconds();
        $this->api('POST', 'device/sync', self::REPORT, $device)->assertJsonPath('child.locate', false);
        $this->api('POST', 'device/location', self::FIX, $device)->assertJson(['locate' => false]);
    }

    public function test_khong_xem_duoc_vi_tri_cua_be_nha_khac(): void
    {
        [, , $deviceId, $device] = $this->linked();
        [$other] = $this->linked('nguoi-khac@example.com');

        $this->api('POST', "devices/$deviceId/locate", [], $other)->assertNotFound();
        $this->api('DELETE', "devices/$deviceId/locate", [], $other)->assertNotFound();
        $this->api('POST', "devices/$deviceId/locate", [], $device)->assertForbidden();
        $this->api('POST', 'device/location', self::FIX, $other)->assertForbidden();
    }

    public function test_vi_tri_sai_bi_tu_choi(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/locate", [], $admin);

        foreach ([
            ['lat' => 91, 'lng' => 0], ['lat' => 0, 'lng' => 181], ['lat' => 'x', 'lng' => 0],
            ['lng' => 10], ['lat' => 10], ['lat' => 0, 'lng' => 0, 'accuracy' => -1],
        ] as $bad) {
            $this->api('POST', 'device/location', $bad, $device)->assertUnprocessable();
        }
        $this->assertNull(Device::find($deviceId)->location());
    }

    public function test_go_may_hoac_xoa_be_thi_xoa_vi_tri(): void
    {
        [$admin, , $deviceId, $device] = $this->linked();
        $this->api('POST', "devices/$deviceId/locate", [], $admin);
        $this->api('POST', 'device/location', self::FIX, $device);
        $this->api('DELETE', 'device', [], $device)->assertNoContent();
        $this->assertNull(Device::find($deviceId));
    }

    public function test_bao_cao_quyen_vi_tri(): void
    {
        [$admin, , , $device] = $this->linked();
        $this->api('POST', 'device/sync', self::REPORT + ['location' => true], $device)->assertOk();
        $this->api('GET', 'children', [], $admin)->assertJsonPath('children.0.devices.0.report.location', true);
    }
}
