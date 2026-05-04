<?php
/**
 * ACF Field Group: Nutrition Facts
 * Import this via ACF → Tools → Import, or place in your theme's
 * includes/ directory and call acf_add_local_field_group() directly.
 *
 * Attach to: WooCommerce products
 */

if (function_exists('acf_add_local_field_group')) :

acf_add_local_field_group([
    'key'    => 'group_nutrition_facts',
    'title'  => 'Nutričné hodnoty (Nutrition Facts)',
    'fields' => [
        [
            'key'          => 'field_nutrition_table',
            'label'        => 'Nutričná tabuľka',
            'name'         => 'nutrition_facts',
            'type'         => 'repeater',
            'instructions' => 'Pridaj každú nutričnú hodnotu ako riadok.',
            'min'          => 1,
            'layout'       => 'table',
            'button_label' => '+ Pridať riadok',
            'sub_fields'   => [
                [
                    'key'          => 'field_ingredient',
                    'label'        => 'Zložka',
                    'name'         => 'ingredient',
                    'type'         => 'text',
                    'placeholder'  => 'napr. Bielkoviny',
                    'column_width' => '50',
                ],
                [
                    'key'          => 'field_amount',
                    'label'        => 'Množstvo',
                    'name'         => 'amount',
                    'type'         => 'text',
                    'placeholder'  => 'napr. 24 g',
                    'column_width' => '50',
                ],
            ],
        ],
        [
            'key'          => 'field_serving_size',
            'label'        => 'Veľkosť porcie',
            'name'         => 'serving_size',
            'type'         => 'text',
            'placeholder'  => 'napr. 30 g (1 odmerka)',
            'instructions' => 'Uvedená hodnota na 100 g alebo na porciu.',
        ],
        [
            'key'     => 'field_certifications',
            'label'   => 'Certifikáty',
            'name'    => 'certifications',
            'type'    => 'checkbox',
            'choices' => [
                'gmp'      => 'GMP Certified',
                'iso22000' => 'ISO 22000',
                'halal'    => 'Halal',
                'vegan'    => 'Vegan',
                'gluten_free' => 'Gluten Free',
            ],
            'layout'  => 'horizontal',
        ],
    ],
    'location' => [
        [
            [
                'param'    => 'post_type',
                'operator' => '==',
                'value'    => 'product',
            ],
        ],
    ],
    'menu_order'            => 0,
    'position'              => 'normal',
    'style'                 => 'default',
    'label_placement'       => 'top',
    'instruction_placement' => 'label',
]);

endif;
