<?php

namespace App\Http\Controllers;

use App\Models\Child;
use Illuminate\Http\Request;
use Illuminate\Http\Response;
use Illuminate\Validation\Rule;

/** Các việc tài khoản quản trị làm với tài khoản con của mình. */
class ChildController extends Controller
{
    public function index(Request $request): array
    {
        return ['children' => $request->user()->children()->orderBy('id')->get()->map->overview()];
    }

    public function store(Request $request): array
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:50'],
            'level' => ['required', Rule::in(Child::LEVELS)],
        ]);

        return $this->reply($request->user()->children()->create($data));
    }

    public function update(Request $request, int $id): array
    {
        $child = $this->find($request, $id);
        $child->update($request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:50'],
            'active' => ['sometimes', 'boolean'],
            // Trên máy phát triển cho phép lượt 1 phút để demo.
            'session_minutes' => ['sometimes', 'integer', app()->isLocal() ? 'between:1,60' : 'between:15,60'],
            'required_count' => ['sometimes', 'integer', 'between:3,10'],
            'level' => ['sometimes', Rule::in(Child::LEVELS)],
            'kinds' => ['sometimes', 'array', 'min:1'],
            'kinds.*' => ['distinct', Rule::in(Child::KINDS)],
        ]));

        return $this->reply($child);
    }

    public function destroy(Request $request, int $id): Response
    {
        $this->find($request, $id)->delete();

        return response()->noContent();
    }

    public function code(Request $request, int $id): array
    {
        $child = $this->find($request, $id);

        return ['code' => $child->newLinkCode(), 'expires_at' => $child->link_code_expires_at];
    }

    public function grant(Request $request, int $id): array
    {
        $child = $this->find($request, $id);
        $child->increment('grants');

        return $this->reply($child);
    }

    private function find(Request $request, int $id): Child
    {
        return $request->user()->children()->findOrFail($id);
    }

    private function reply(Child $child): array
    {
        return ['child' => $child->overview()];
    }
}
