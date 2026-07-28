<?php
require __DIR__ . '/vendor/autoload.php';
$app = require_once __DIR__ . '/bootstrap/app.php';
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();

$s = App\Space::first();
$s->custom_provisioning_overwrite_all = 1;
$s->save();
echo "Overwrite enabled!\n";
