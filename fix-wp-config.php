<?php
$path = '/var/www/html/wp-config.php';
$content = file_get_contents($path);

// Remove all Redis defines
$content = preg_replace("/define\(\s*'WP_REDIS_.*?',\s*.*?\s*\);/", "", $content);

// Ensure <?php is at the very beginning and no extra whitespace
$content = trim($content);
if (strpos($content, "<?php") !== 0) {
    // If we stripped too much
    $content = "<?php\n" . ltrim($content, "<?php\n");
}

file_put_contents($path, $content);
echo "Cleaned up wp-config.php.\n";
