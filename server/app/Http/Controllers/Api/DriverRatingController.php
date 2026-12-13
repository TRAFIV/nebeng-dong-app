<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\Driver;
use App\Models\TripRating;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class DriverRatingController extends Controller
{
    public function __invoke(Request $request, Driver $driver): JsonResponse
    {
        abort_unless($request->user()->role === User::ROLE_PASSENGER, 403, 'Hanya untuk penumpang.');
        $request->validate(['page' => ['sometimes', 'integer', 'min:1', 'max:2147483647']]);

        $ratings = TripRating::query()
            ->join('trips', 'trips.id', '=', 'trip_ratings.trip_id')
            ->where('trips.driver_id', $driver->id)
            ->where('trips.status', 'completed');

        // Rating awal pengemudi tidak punya ulasan yang bisa ditampilkan.
        $distribution = array_fill(1, 5, 0);
        $sum = 0;
        foreach ((clone $ratings)->selectRaw('score, COUNT(*) AS votes')->groupBy('score')->get() as $row) {
            $distribution[$row->score] = (int) $row->votes;
            $sum += $row->score * $row->votes;
        }
        $total = array_sum($distribution);
        $page = $ratings->join('users', 'users.id', '=', 'trips.passenger_id')
            ->orderByDesc('trip_ratings.created_at')->orderByDesc('trip_ratings.id')
            ->paginate(10, ['users.name', 'trip_ratings.score', 'trip_ratings.comment', 'trip_ratings.created_at'], total: $total);

        return response()->json(['data' => [
            'summary' => [
                'average' => $total ? round($sum / $total, 1) : null,
                'total' => $total,
                'distribution' => $distribution,
            ],
            'reviews' => $page->getCollection()->map(fn (TripRating $rating) => [
                'reviewer_name' => $this->shortName($rating->name),
                'score' => $rating->score,
                'comment' => $this->publicComment($rating->comment, $rating->name),
                'created_at' => $rating->created_at->timezone('Asia/Jakarta')->toDateString(),
            ]),
            'meta' => [
                'current_page' => $page->currentPage(),
                'last_page' => $page->lastPage(),
                'per_page' => $page->perPage(),
            ],
        ]]);
    }

    private function publicComment(?string $comment, string $name): ?string
    {
        if ($comment === null) {
            return null;
        }

        $text = preg_replace('/\S+@\S+/u', '[email]', $comment);
        $name = trim($name);
        if ($name === '') {
            return $text;
        }

        return preg_replace('/(?<!\pL)'.preg_quote($name, '/').'(?!\pL)/iu', '[nama]', $text);
    }

    private function shortName(string $name): string
    {
        $parts = preg_split('/\s+/u', $name, -1, PREG_SPLIT_NO_EMPTY);
        if (! $parts || str_contains($name, '@')) {
            return 'Penumpang';
        }
        if (count($parts) === 1) {
            return mb_substr($parts[0], 0, 1).'***';
        }

        return $parts[0].' '.mb_strtoupper(mb_substr(end($parts), 0, 1)).'.';
    }
}
