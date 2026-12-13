<?php

namespace App\Console\Commands;

use App\Models\Trip;
use App\Models\User;
use App\Services\PushNotifier;
use Carbon\CarbonInterface;
use Illuminate\Console\Command;
use Illuminate\Database\UniqueConstraintViolationException;
use Illuminate\Support\Facades\DB;

class SendWeeklySummary extends Command
{
    protected $signature = 'summary:send';

    protected $description = 'Kirim rekap perjalanan Senin sampai Minggu ini kepada penumpang';

    public function handle(PushNotifier $push): int
    {
        $monday = now('Asia/Jakarta')->startOfWeek(CarbonInterface::MONDAY);
        $start = $monday->toDateString();
        $totals = Trip::query()
            ->select('passenger_id')
            ->selectRaw('COUNT(*) AS trip_count, SUM(fare) AS total_fare, SUM(CASE WHEN fare = 0 THEN 1 ELSE 0 END) AS unset_count')
            ->where('status', 'completed')
            ->where('trip_date', '>=', $start)
            ->where('trip_date', '<', $monday->copy()->addWeek()->toDateString())
            ->groupBy('passenger_id');

        $passengers = User::query()->joinSub($totals, 'totals', 'users.id', '=', 'totals.passenger_id')
            ->where('users.role', User::ROLE_PASSENGER)
            ->select('users.*', 'totals.trip_count', 'totals.total_fare', 'totals.unset_count');

        $sent = 0;
        foreach ($passengers->lazyById(200, 'users.id', 'id') as $passenger) {
            $key = ['passenger_id' => $passenger->id, 'week_start' => $start];
            try {
                // Klaim sebelum mengirim agar dua proses tidak mengirim rekap yang sama.
                DB::table('weekly_summaries')->insert($key);
            } catch (UniqueConstraintViolationException) {
                continue;
            }

            $body = $this->message((int) $passenger->trip_count, (int) $passenger->total_fare, (int) $passenger->unset_count);
            if ($push->send($passenger, 'summary', $monday->format('Ymd'), 'Rekap perjalanan mingguan', $body) === 0) {
                // Jika belum ada HP yang menerima, percobaan berikutnya tetap boleh berjalan.
                DB::table('weekly_summaries')->where($key)->delete();

                continue;
            }
            $sent++;
        }

        $this->info("Rekap terkirim untuk {$sent} penumpang.");

        return self::SUCCESS;
    }

    private function message(int $count, int $total, int $unset): string
    {
        $intro = "Minggu ini kamu nebeng {$count}x";
        $amount = 'Rp'.number_format($total, 0, ',', '.');

        return match (true) {
            $unset === $count => "{$intro}. Ongkos belum diatur.",
            $unset > 0 => "{$intro}. Ongkos tercatat {$amount}, {$unset} perjalanan belum diatur ongkosnya.",
            default => "{$intro}, total ongkos {$amount}",
        };
    }
}
