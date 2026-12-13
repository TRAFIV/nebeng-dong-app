<?php

namespace Tests;

use Illuminate\Foundation\Testing\TestCase as BaseTestCase;
use Illuminate\Support\Carbon;

abstract class TestCase extends BaseTestCase
{
    /** Selasa pagi WIB, sebelum jam cabut mana pun: hasil tes tidak bergantung jam laptop. */
    protected function setUp(): void
    {
        parent::setUp();
        $this->travelTo(Carbon::parse('2026-12-15 06:00', 'Asia/Jakarta'));
    }
}
