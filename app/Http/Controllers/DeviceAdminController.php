<?php

namespace App\Http\Controllers;

use App\Models\Device;
use App\Models\Screenshot;
use Illuminate\Http\Request;
use Illuminate\Http\Response;

/** Các việc tài khoản quản trị làm với một máy của bé. */
class DeviceAdminController extends Controller
{
    public function update(Request $request, int $id): array
    {
        $device = $this->find($request, $id);
        $device->update($request->validate([
            'name' => ['sometimes', 'nullable', 'string', 'max:50'],
        ]));

        return $this->reply($device);
    }

    public function destroy(Request $request, int $id): array
    {
        $device = $this->find($request, $id);
        $child = $device->child;
        $device->delete();

        return ['child' => $child->load('devices')->overview()];
    }

    /** Cho máy này một lượt chơi mới, không cần làm bài. */
    public function grant(Request $request, int $id): array
    {
        $device = $this->find($request, $id);
        $device->increment('grants');

        return $this->reply($device);
    }

    /**
     * Bố mẹ đang mở trang xem màn hình của máy này và hỏi lại mỗi vài giây. Mỗi lần hỏi, máy được
     * phép gửi ảnh thêm {@see Device::WATCH_SECONDS} giây nữa. [after] là lúc chụp ảnh bố mẹ đang có.
     */
    public function screen(Request $request, int $id): array
    {
        $after = $request->validate(['after' => ['nullable', 'integer', 'min:0']])['after'] ?? 0;
        $device = $this->find($request, $id);
        $device->forceFill(['watch_until' => now()->addSeconds(Device::WATCH_SECONDS)])->save();
        Screenshot::dropExpired();

        return ['screen' => $device->screenshot?->view($after)];
    }

    /** Bố mẹ đóng trang xem màn hình: máy thôi gửi ảnh, ảnh trên máy chủ bị xoá. */
    public function stopScreen(Request $request, int $id): Response
    {
        $device = $this->find($request, $id);
        $device->forceFill(['watch_until' => null])->save();
        $device->screenshot()->delete();

        return response()->noContent();
    }

    /** Bố mẹ đang mở trang vị trí của máy này và hỏi lại mỗi vài giây. */
    public function locate(Request $request, int $id): array
    {
        $device = $this->find($request, $id);
        $device->forceFill(['locate_until' => now()->addSeconds(Device::WATCH_SECONDS)])->save();

        return ['location' => $device->location()];
    }

    /** Bố mẹ đóng trang vị trí: máy thôi gửi vị trí. Vị trí cũ vẫn giữ để xem lần sau. */
    public function stopLocate(Request $request, int $id): Response
    {
        $device = $this->find($request, $id);
        $device->forceFill(['locate_until' => null])->save();

        return response()->noContent();
    }

    /** Chỉ tìm trong các máy thuộc về các bé của tài khoản này. */
    private function find(Request $request, int $id): Device
    {
        return Device::whereHas('child', fn ($query) => $query->where('user_id', $request->user()->id))
            ->findOrFail($id);
    }

    private function reply(Device $device): array
    {
        return ['child' => $device->child->load('devices')->overview()];
    }
}
