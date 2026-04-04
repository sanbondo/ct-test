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

var st = global.BattleRuntime.board.analysis.get_tile_overlay_state(grid_x, grid_y);
if (st.target) {
	var color = c_yellow;
	var alpha = 0.5;
	
	draw_iso_tile(grid_x, grid_y, height, color, alpha);
}

if (st.zoc) {
}

if (st.move) {
	var color = c_red;
	var alpha = 0.5;
	
	if (st.threat) {
		color = c_purple;
		alpha += 0.1 * (st.threatStrength - 1);
	}

	draw_iso_tile(grid_x, grid_y, height, color, alpha);

	if (st.threatStrength > 1){
		draw_set_font(Font1);
		draw_set_halign(fa_center);
		draw_set_valign(fa_middle);
		draw_set_color(c_white);
		draw_set_alpha(1);
		
		var p = iso_to_screen_elev(grid_x, grid_y, height);
		draw_text(p.x * ISO_SCALE, p.y * ISO_SCALE, string(st.threatStrength));

		draw_set_valign(fa_top);
	}
}

