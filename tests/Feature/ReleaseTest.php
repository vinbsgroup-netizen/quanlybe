<?php

namespace Tests\Feature;

use Illuminate\Support\Facades\File;
use Tests\TestCase;

class ReleaseTest extends TestCase
{
    private string $public;

    protected function setUp(): void
    {
        parent::setUp();
        $this->public = sys_get_temp_dir().'/quanlybe-'.uniqid();
        File::makeDirectory("$this->public/download", recursive: true);
        $this->app->usePublicPath($this->public);
    }

    protected function tearDown(): void
    {
        File::deleteDirectory($this->public);
        parent::tearDown();
    }

    public function test_chua_phat_hanh_ban_nao(): void
    {
        $this->getJson('/api/release')->assertOk()->assertExactJson(['android' => null]);
    }

    public function test_lay_ban_co_so_ban_dung_lon_nhat(): void
    {
        foreach (['quanlybe-1.9.0-9.apk', 'quanlybe-1.10.0-10.apk', 'quanlybe-1.2.0-2.apk', 'app-release.apk', 'quanlybe-2.0.0-99.apk.tmp'] as $name) {
            File::put("$this->public/download/$name", '');
        }

        $this->getJson('/api/release')->assertOk()->assertExactJson(['android' => [
            'version' => '1.10.0', 'build' => 10, 'url' => url('download/quanlybe-1.10.0-10.apk'),
        ]]);
    }
}
