<?php
// config-plugins.php
// Setup script for BlueprintPharm plugins

// 1. WP-Optimize Settings
if ( function_exists('WPO') ) {
    $options = WPO()->get_options();
    $options->update_option('enable-page-caching', 'true');
    $options->update_option('enable-minify', 'true');
    echo "WP-Optimize: Page caching and Minify enabled.\n";
} else {
    echo "WP-Optimize not found or not active.\n";
}

// 2. RankMath Modules
$rm_modules = get_option('rank_math_modules', array());
$rm_modules[] = 'sitemap';
$rm_modules[] = 'woocommerce';
$rm_modules[] = 'schema';
update_option('rank_math_modules', array_unique($rm_modules));
echo "RankMath: WooCommerce, Sitemap, and Schema modules enabled.\n";

// 3. Polylang Settings
$polylang_options = get_option('polylang');
if (!is_array($polylang_options)) {
    $polylang_options = array();
}
$polylang_options['browser'] = 0;
$polylang_options['rewrite'] = 1;
$polylang_options['post_types'] = array('post', 'page', 'product');
$polylang_options['taxonomies'] = array('category', 'post_tag', 'product_cat', 'product_tag');

update_option('polylang', $polylang_options);
echo "Polylang: Base options configured for WooCommerce.\n";
