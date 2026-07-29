<?php
require __DIR__ . '/vendor/autoload.php';
$app = require_once __DIR__ . '/bootstrap/app.php';
$kernel = $app->make(Illuminate\Contracts\Console\Kernel::class);
$kernel->bootstrap();

$s = App\Space::first();
$s->custom_provisioning_entries = "[proxy_0]\nreg_proxy=\"<sip:192.168.29.214:5065;transport=tcp>\"\nreg_route=\"<sip:192.168.29.214:5065;transport=tcp>\"\nreg_sendregister=1\npublish=1\n\n[misc]\nconference_factory_uri=\"sip:conference-factory@192.168.29.214\"\n";
$s->save();
echo "Space updated with conference_factory_uri!\n";
