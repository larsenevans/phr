<?php
$mysqli = new mysqli('db', 'wordpress', 'wordpress', 'wordpress');
if ($mysqli->connect_error) {
    die('Connect Error (' . $mysqli->connect_errno . ') ' . $mysqli->connect_error);
}
echo 'Connection OK: ' . $mysqli->host_info . "\n";
$mysqli->close();
