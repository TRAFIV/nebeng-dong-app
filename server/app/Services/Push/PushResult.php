<?php

namespace App\Services\Push;

enum PushResult
{
    case Sent;

    case InvalidToken;

    case Failed;

    case Skipped;
}
