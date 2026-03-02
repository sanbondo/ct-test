// Optional selection ring
if (selected) {
    draw_set_color(c_aqua);
    draw_set_alpha(0.55);
	draw_iso_tile(x, y, grid_h, c_aqua, 0.55);
}

// Draw sprite normally (origin at feet recommended)
draw_sprite_ext_scaled(sprite_index, image_index, x, y - grid_h * TILE_H / 2, image_xscale, image_yscale, image_angle, c_white, image_alpha);