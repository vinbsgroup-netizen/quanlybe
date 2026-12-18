<?php

namespace App\Http\Controllers;

/**
 * Bản ứng dụng mới nhất để máy đang dùng bản cũ biết mà cập nhật. Phát hành bản mới là chép tệp
 * `quanlybe-<tên bản>-<số bản dựng>.apk` vào public/download, không cần sửa gì khác.
 */
class ReleaseController extends Controller
{
    public function __invoke(): array
    {
        $latest = null;
        foreach (glob(public_path('download/*.apk')) as $file) {
            $name = basename($file);
            if (! preg_match('/^quanlybe-(\d+(?:\.\d+)*)-(\d+)\.apk$/', $name, $part)) {
                continue;
            }
            $build = (int) $part[2];
            if ($build > ($latest['build'] ?? 0)) {
                $latest = ['version' => $part[1], 'build' => $build, 'url' => asset("download/$name")];
            }
        }

        return ['android' => $latest];
    }
}
