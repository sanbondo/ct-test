draw_sprite_ext(sprite_index, image_index, x * ISO_SCALE, y * ISO_SCALE, image_xscale * ISO_SCALE, image_yscale * ISO_SCALE, image_angle, image_blend, image_alpha);

if (image_index >= image_number - 1) {
	instance_destroy();
}