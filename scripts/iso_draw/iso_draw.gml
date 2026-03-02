function iso_draw_get_depth (i, j) {
	var w = oIso._MapW;
	var h = oIso._MapH;
	var r = abs(i) + abs(j);
	var d = r + (j - 1) + i;

	return d * 2;
}


function draw_sprite_ext_scaled (sprite, subimg, x, y, xscale, yscale, rot, col, alpha) {
	draw_sprite_ext(sprite, subimg, ISO_SCALE * x, ISO_SCALE * y, ISO_SCALE * xscale, ISO_SCALE * yscale, rot, col, alpha);
}


function draw_triangle_scaled (x1, y1, x2, y2, x3, y3, outline) {
	draw_triangle(ISO_SCALE * x1, ISO_SCALE * y1, ISO_SCALE * x2, ISO_SCALE * y2, ISO_SCALE * x3, ISO_SCALE * y3, outline);
}


function draw_iso_tile (i, j, h, color, alpha, raw_position=false) {
	var p = iso_to_screen_elev(i, j, h);
	var tw = TILE_W;
	var th = TILE_H;
	
	if (raw_position) {
		p = { x: i, y: j - TILE_H * h / 2 };
	}
	
	draw_set_alpha(alpha);
	draw_set_color(color);
	draw_triangle_scaled(p.x, p.y - th/2,  p.x - tw/2, p.y, p.x + tw/2, p.y, false);
	draw_triangle_scaled(p.x, p.y + th/2,  p.x - tw/2, p.y, p.x + tw/2, p.y, false);
	draw_set_alpha(1);
	
	delete p;
}
