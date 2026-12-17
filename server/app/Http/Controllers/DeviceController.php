<?php

namespace App\Http\Controllers;

use App\Models\Child;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/** Các việc máy của bé làm. */
class DeviceController extends Controller
{
    public function link(Request $request): array
    {
        $data = $request->validate([
            'code' => ['required', 'string', 'max:20'],
            'platform' => ['required', 'in:android,ios'],
        ]);
        $child = Child::claim($data['code'], $data['platform']);
        abort_unless((bool) $child, 422, 'Mã liên kết không đúng hoặc đã hết hạn. Bố mẹ tạo mã mới rồi thử lại nhé.');

        // Mỗi tài khoản con chỉ gắn với một máy; máy cũ mất liên kết.
        $child->tokens()->delete();

        return [
            'token' => $child->createToken('device', ['device'])->plainTextToken,
            'child' => $child->config(),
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
        ]);
        $child = $request->user();
        $child->forceFill(['report' => $report, 'seen_at' => now()])->save();

        return ['child' => $child->config()];
    }

    public function destroy(Request $request): Response
    {
        $request->user()->unlinkDevice();

        return response()->noContent();
    }
}
