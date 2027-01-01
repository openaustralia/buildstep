<?php
require_once 'vendor/autoload.php';
require_once 'vendor/openaustralia/scraperwiki/scraperwiki.php';

$dom = new DOMDocument();
$dom->loadHTML('<h1>hello from php</h1>');
scraperwiki::save_sqlite(['name'], ['name' => $dom->getElementsByTagName('h1')->item(0)->textContent]);
