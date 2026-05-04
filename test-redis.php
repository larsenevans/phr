<?php
$redis = new Redis();
try {
    if ($redis->connect('172.18.0.2', 6379)) {
        echo "SUCCESS: Connected to Redis at 172.18.0.2\n";
    } else {
        echo "FAILURE: Could not connect to Redis at 172.18.0.2\n";
    }
} catch (Exception $e) {
    echo "ERROR: " . $e->getMessage() . "\n";
}
