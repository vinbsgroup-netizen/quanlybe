<?php

namespace App\Http\Controllers;

use App\Models\Child;
use App\Models\Screenshot;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/** Các việc một máy của bé làm. */
class DeviceController extends Controller
{
    public function link(Request $request): array
    {
        $data = $request->validate([
            'code' => ['required', 'string', 'max:20'],
            'platform' => ['required', 'in:android,ios'],
        ]);
        $child = Child::claimCode($data['code']);
        abort_unless((bool) $child, 422, 'Mã liên kết không đúng hoặc đã hết hạn. Bố mẹ tạo mã mới rồi thử lại nhé.');

        // Thêm một máy mới cho bé; các máy khác của bé vẫn giữ nguyên.
        $device = $child->devices()->create([
            'platform' => $data['platform'],
            'linked_at' => now(),
            'seen_at' => now(),
        ]);

        return [
            'token' => $device->createToken('device', ['device'])->plainTextToken,
            'child' => $device->config(),
        ];
    }

    public function sync(Request $request): array
    {
        $report = $request->validate([
            'ready' => ['required', 'boolean'],
            'locked' => ['required', 'boolean'],
            // iOS không cho biết bé đã chơi bao lâu, nên các trường thời gian có thể vắng mặt.
            'remaining_ms' => ['nullable', 'integer', 'min:0'],
            'played_ms' => ['nullable', 'integer', 'min:0'],
            'locks' => ['required', 'integer', 'min:0'],
            'apps' => ['present', 'array', 'max:8'],
            'apps.*.label' => ['required', 'string', 'max:200'],
            'apps.*.ms' => ['required', 'integer', 'min:0'],
            // Tổng trong ngày theo dạng bài: [số câu đúng, số câu sai].
            'results' => ['present', 'array:'.implode(',', Child::KINDS)],
            'results.*' => ['array', 'size:2'],
            'results.*.*' => ['integer', 'min:0'],
            // Những câu hỏi máy vừa đưa ra, cũ trước mới sau. Chưa trả lời thì correct là null.
            'questions' => ['present', 'array', 'max:30'],
            'questions.*.at' => ['required', 'integer', 'min:0'],
            'questions.*.kind' => ['required', Rule::in(Child::KINDS)],
            'questions.*.text' => ['required', 'string', 'max:300'],
            'questions.*.solution' => ['required', 'string', 'max:200'],
            'questions.*.given' => ['nullable', 'string', 'max:200'],
            'questions.*.correct' => ['nullable', 'boolean'],
            // Ba trường này vắng mặt khi máy chạy bản cũ, hoặc máy không hỗ trợ.
            // Máy đã bật quyền cho bố mẹ xem màn hình chưa. iOS không có chức năng này.
            'screen' => ['nullable', 'boolean'],
            // Máy đang dùng một bộ lọc chặn web người lớn.
            'web_filter' => ['nullable', 'boolean'],
            // Máy đã cấp quyền vị trí chưa. Null khi máy chạy bản cũ.
            'location' => ['nullable', 'boolean'],
        ]);
        $device = $request->user();
        $device->forceFill(['report' => $report, 'seen_at' => now()])->save();
        // Không có lịch chạy định kỳ trên hosting, nên dọn ảnh cũ mỗi khi có máy đồng bộ.
        Screenshot::dropExpired();

        return ['child' => $device->config()];
    }

    /** Ảnh màn hình mới nhất, chỉ nhận khi bố mẹ đang mở trang xem màn hình của máy này. */
    public function screen(Request $request): array
    {
        $data = $request->validate([
            'image' => ['required', 'string', 'max:'.Screenshot::MAX_BASE64],
            'app' => ['nullable', 'string', 'max:200'],
        ]);
        $device = $request->user();
        if (! $device->watched()) {
            return ['watch' => false];
        }
        $jpeg = base64_decode($data['image'], true);
        abort_unless($jpeg !== false && str_starts_with($jpeg, "\xFF\xD8\xFF"), 422, 'Ảnh không hợp lệ.');
        $device->screenshot()->updateOrCreate([], [
            'image' => $data['image'], 'app' => $data['app'] ?? null, 'taken_at' => now(),
        ]);

        return ['watch' => true];
    }

    /** Vị trí mới nhất, chỉ nhận khi bố mẹ đang mở trang vị trí của máy này. */
    public function location(Request $request): array
    {
        $data = $request->validate([
            'lat' => ['required', 'numeric', 'between:-90,90'],
            'lng' => ['required', 'numeric', 'between:-180,180'],
            'accuracy' => ['nullable', 'numeric', 'min:0', 'max:100000'],
        ]);
        $device = $request->user();
        if (! $device->located()) {
            return ['locate' => false];
        }
        $device->forceFill([
            'latitude' => $data['lat'], 'longitude' => $data['lng'],
            'accuracy' => $data['accuracy'] ?? null, 'located_at' => now(),
        ])->save();

        return ['locate' => true];
    }

    /** Máy tự gỡ liên kết: xoá hẳn máy này khỏi hồ sơ bé. */
    public function destroy(Request $request): Response
    {
        $request->user()->delete();

        return response()->noContent();
    }
}
