<?php
/**
 * Theme Name: FitSupplements Child
 * Theme URI:  https://blueprintpharm.sk
 * Description: Child theme of Astra — BlueprintPharm Fitness Supplements e-shop.
 *              Custom: dark header, hero section, product cards, trust signals.
 * Version: 1.0.0
 * Author: BlueprintPharm
 * Template: astra
 * Text Domain: fitsupplements-child
 */

/** @noinspection PhpUndefinedFunctionInspection */
/** @noinspection PhpUndefinedClassInspection */

defined('ABSPATH') || exit;

// ── Enqueue parent + child styles ─────────────────────────────────────────
add_action('wp_enqueue_scripts', function (): void {
    // Parent Astra styles
    wp_enqueue_style(
        'astra-parent-style',
        get_template_directory_uri() . '/style.css',
        [],
        wp_get_theme('astra')->get('Version')
    );

    // Child theme styles
    wp_enqueue_style(
        'fitsupplements-child-style',
        get_stylesheet_directory_uri() . '/style.css',
        ['astra-parent-style'],
        wp_get_theme()->get('Version')
    );

    // Custom fonts (Inter + Montserrat from Google Fonts)
    wp_enqueue_style(
        'blueprintpharm-fonts',
        'https://fonts.googleapis.com/css2?family=Inter:wght@300;400;500;600;700&family=Montserrat:wght@700;800;900&display=swap',
        [],
        null
    );
});

// ── Theme supports ─────────────────────────────────────────────────────────
add_action('after_setup_theme', function (): void {
    add_theme_support('woocommerce');
    add_theme_support('wc-product-gallery-zoom');
    add_theme_support('wc-product-gallery-lightbox');
    add_theme_support('wc-product-gallery-slider');
    add_theme_support('align-wide');
    add_theme_support('custom-logo', [
        'height'      => 60,
        'width'       => 200,
        'flex-width'  => true,
        'flex-height' => true,
    ]);
});

// ── Register custom widget areas ───────────────────────────────────────────
add_action('widgets_init', function (): void {
    register_sidebar([
        'name'          => __('Footer Column 1', 'fitsupplements-child'),
        'id'            => 'footer-col-1',
        'before_widget' => '<div class="footer-widget">',
        'after_widget'  => '</div>',
        'before_title'  => '<h4 class="footer-widget__title">',
        'after_title'   => '</h4>',
    ]);
    register_sidebar([
        'name'          => __('Footer Column 2', 'fitsupplements-child'),
        'id'            => 'footer-col-2',
        'before_widget' => '<div class="footer-widget">',
        'after_widget'  => '</div>',
        'before_title'  => '<h4 class="footer-widget__title">',
        'after_title'   => '</h4>',
    ]);
});

// ── Custom WooCommerce product card: add nutritional badge ─────────────────
add_action('woocommerce_after_shop_loop_item_title', function (): void {
    global $product;
    if (!$product) return;
    $protein = get_field('protein_per_serving', $product->get_id());
    if ($protein) {
        echo '<span class="product-badge product-badge--protein">' . esc_html($protein) . 'g proteín / porciu</span>';
    }
}, 5);

// ── Trust signal shortcode [pharm_trust_bar] ──────────────────────────────
add_shortcode('pharm_trust_bar', function (): string {
    ob_start(); ?>
    <div class="trust-bar">
        <div class="trust-bar__item">
            <span class="trust-bar__icon">🧪</span>
            <span class="trust-bar__text">Certifikované EU laboratória</span>
        </div>
        <div class="trust-bar__item">
            <span class="trust-bar__icon">🚚</span>
            <span class="trust-bar__text">Doprava zadarmo nad 49 €</span>
        </div>
        <div class="trust-bar__item">
            <span class="trust-bar__icon">↩️</span>
            <span class="trust-bar__text">30-dňová záruka vrátenia</span>
        </div>
        <div class="trust-bar__item">
            <span class="trust-bar__icon">🔒</span>
            <span class="trust-bar__text">Bezpečná platba SSL</span>
        </div>
    </div>
    <?php
    return ob_get_clean();
});

// ── Nutritional table shortcode [pharm_nutrition product_id="123"] ─────────
add_shortcode('pharm_nutrition', function (array $atts): string {
    $atts = shortcode_atts(['product_id' => get_the_ID()], $atts);
    $pid  = (int) $atts['product_id'];
    if (!$pid) return '';

    $fields = [
        'Energia'       => get_field('nutrition_energy', $pid),
        'Bielkoviny'    => get_field('nutrition_protein', $pid),
        'Sacharidy'     => get_field('nutrition_carbs', $pid),
        '– z toho cukry' => get_field('nutrition_sugars', $pid),
        'Tuk'           => get_field('nutrition_fat', $pid),
        'Soľ'           => get_field('nutrition_salt', $pid),
    ];

    ob_start(); ?>
    <table class="pharm-nutrition-table">
        <thead>
            <tr>
                <th>Výživová hodnota</th>
                <th>na 100 g</th>
                <th>na porciu</th>
            </tr>
        </thead>
        <tbody>
        <?php foreach ($fields as $label => $value):
            if (!$value) continue; ?>
            <tr>
                <td><?= esc_html($label) ?></td>
                <td><?= esc_html($value['per_100g'] ?? '—') ?></td>
                <td><?= esc_html($value['per_serving'] ?? '—') ?></td>
            </tr>
        <?php endforeach; ?>
        </tbody>
    </table>
    <?php
    return ob_get_clean();
});
