<?php
/**
 * Plugin Name: BlueprintPharm Must-Use Setup
 * Description: Core configuration for BlueprintPharm e-shop (Redis, SMTP, security hardening).
 *              Loaded automatically as a must-use plugin — no activation needed.
 * Version: 1.0.0
 * Author: BlueprintPharm
 */

defined('ABSPATH') || exit;

/** @noinspection PhpUndefinedFunctionInspection */
/** @noinspection PhpUndefinedClassInspection */
/** @noinspection PhpUndefinedNamespaceInspection */

// ── 1. Redis Object Cache configuration ────────────────────────────────────
if (!defined('WP_REDIS_HOST'))   define('WP_REDIS_HOST',   getenv('REDIS_HOST')     ?: 'redis');
if (!defined('WP_REDIS_PORT'))   define('WP_REDIS_PORT',   (int)(getenv('REDIS_PORT') ?: 6379));
if (!defined('WP_REDIS_PREFIX')) define('WP_REDIS_PREFIX', 'pharm:');
if (!defined('WP_REDIS_MAXTTL')) define('WP_REDIS_MAXTTL', 86400); // 24 h

// ── 1.1 Tracking Codes (Inject from ENV) ──────────────────────────────────
add_action('wp_head', function (): void {
    $ga_id = getenv('GOOGLE_ANALYTICS_ID');
    if ($ga_id) {
        echo "<!-- Google Analytics -->\n<script async src='https://www.googletagmanager.com/gtag/js?id=" . esc_attr($ga_id) . "'></script>\n";
        echo "<script>window.dataLayer = window.dataLayer || []; function gtag(){dataLayer.push(arguments);} gtag('js', new Date()); gtag('config', '" . esc_attr($ga_id) . "');</script>\n";
    }

    $fb_id = getenv('FACEBOOK_PIXEL_ID');
    if ($fb_id) {
        echo "<!-- FB Pixel -->\n<script>!function(f,b,e,v,n,t,s){if(f.fbq)return;n=f.fbq=function(){n.callMethod?n.callMethod.apply(n,arguments):n.queue.push(arguments)};if(!f._fbq)f._fbq=n;n.push=n;n.loaded=!0;n.version='2.0';n.queue=[];t=b.createElement(e);t.async=!0;t.src=v;s=b.getElementsByTagName(e)[0];s.parentNode.insertBefore(t,s)}(window,document,'script','https://connect.facebook.net/en_US/fbevents.js');fbq('init', '" . esc_attr($fb_id) . "');fbq('track', 'PageView');</script>\n";
    }
}, 1);

// ── 2. SMTP hardening (use env vars, not WP settings UI) ──────────────────
add_action('phpmailer_init', function (\PHPMailer\PHPMailer\PHPMailer $mailer): void {
    $host = getenv('SMTP_HOST');
    if (!$host) return;

    $mailer->isSMTP();
    $mailer->Host       = $host;
    $mailer->Port       = (int)(getenv('SMTP_PORT') ?: 587);
    $mailer->SMTPAuth   = true;
    $mailer->Username   = getenv('SMTP_USER');
    $mailer->Password   = getenv('SMTP_PASS');
    $mailer->SMTPSecure = \PHPMailer\PHPMailer\PHPMailer::ENCRYPTION_STARTTLS;
    $mailer->From       = getenv('SMTP_USER');
    $mailer->FromName   = getenv('SMTP_FROM_NAME') ?: get_bloginfo('name');
});

// ── 3. Security hardening ──────────────────────────────────────────────────

// Remove WP version from HTML head & RSS
remove_action('wp_head', 'wp_generator');
add_filter('the_generator', '__return_empty_string');

// Disable XML-RPC (attack vector)
add_filter('xmlrpc_enabled', '__return_false');

// Disable REST API User Endpoint (prevent user enumeration)
add_filter('rest_endpoints', function (array $endpoints): array {
    if (isset($endpoints['/wp/v2/users'])) unset($endpoints['/wp/v2/users']);
    if (isset($endpoints['/wp/v2/users/(?P<id>[\d]+)'])) unset($endpoints['/wp/v2/users/(?P<id>[\d]+)']);
    return $endpoints;
});

// Remove readme.html, license.txt from heads-up
add_filter('robots_txt', function (string $robots): string {
    $robots .= "\nDisallow: /readme.html\nDisallow: /license.txt\nDisallow: /wp-json/\n";
    return $robots;
});

// Disable file editing in WP Admin (security best practice)
if (!defined('DISALLOW_FILE_EDIT')) define('DISALLOW_FILE_EDIT', true);
if (!defined('DISALLOW_FILE_MODS')) define('DISALLOW_FILE_MODS', false); // allow plugin updates

// ── 4. Security headers (supplement Nginx headers) ────────────────────────
add_action('send_headers', function (): void {
    if (!headers_sent()) {
        header("Permissions-Policy: geolocation=(), microphone=(), camera=()");
        header("Content-Security-Policy: default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval' *.googleapis.com *.gstatic.com; style-src 'self' 'unsafe-inline' *.googleapis.com; font-src 'self' data: *.gstatic.com; img-src 'self' data: *.wp.com *.gravatar.com;");
    }
});

// ── 5. WooCommerce optimizations ───────────────────────────────────────────

// Remove WooCommerce scripts from non-WooCommerce pages
add_action('wp_enqueue_scripts', function (): void {
    if (function_exists('is_woocommerce') && !is_woocommerce() && !is_cart() && !is_checkout()) {
        wp_dequeue_style('woocommerce-general');
        wp_dequeue_style('woocommerce-layout');
        wp_dequeue_style('woocommerce-smallscreen');
    }
}, 99);

// ── 6. Image optimization ──────────────────────────────────────────────────

// Force WebP conversion for uploads (requires GD with WebP support)
add_filter('wp_handle_upload_prefilter', function (array $file): array {
    // WebP conversion is handled by WP-Optimize plugin
    // This filter is a placeholder for custom logic if needed
    return $file;
});

// ── 7. Polylang: WooCommerce currency per language ─────────────────────────
add_filter('woocommerce_currency', function (string $currency): string {
    if (!function_exists('pll_current_language')) return $currency;
    $lang = pll_current_language('slug');
    $map  = ['sk' => 'EUR', 'cz' => 'CZK', 'en' => 'EUR', 'de' => 'EUR', 'hu' => 'HUF'];
    return $map[$lang] ?? $currency;
});

// ── 8. Custom product structured data (SEO) ───────────────────────────────
add_action('woocommerce_single_product_summary', function (): void {
    global $product;
    if (!$product instanceof \WC_Product) return;

    $data = [
        '@context'    => 'https://schema.org',
        '@type'       => 'Product',
        'name'        => $product->get_name(),
        'description' => wp_strip_all_tags($product->get_short_description()),
        'sku'         => $product->get_sku(),
        'offers'      => [
            '@type'         => 'Offer',
            'price'         => $product->get_price(),
            'priceCurrency' => get_woocommerce_currency(),
            'availability'  => $product->is_in_stock()
                ? 'https://schema.org/InStock'
                : 'https://schema.org/OutOfStock',
            'url'           => get_permalink($product->get_id()),
        ],
    ];
    echo '<script type="application/ld+json">' . wp_json_encode($data, JSON_UNESCAPED_UNICODE) . '</script>';
}, 60);
