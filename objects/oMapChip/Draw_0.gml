// draw sprites
var alpha = 1;

for (var k=0; k<array_length(sprites); k++) {
	var h = sprites[k].height;
	var spr = sprites[k].index;
		
	var p = iso_to_screen_elev(grid_x, grid_y, h);
	if (sprite_exists(spr)) {
		draw_sprite_ext_scaled(spr, 0, p.x, p.y, 1, 1, 0, c_white, alpha);
	}
}
			
for (var k=0; k<array_length(colors); k++) {
	var color_obj = colors[k];
	var color_data = variable_struct_get(oIso.GridHighlight, color_obj.ID);
	
	if (color_obj.show) {
		draw_iso_tile(grid_x, grid_y, height, color_data.color, color_data.alpha);
	}
}