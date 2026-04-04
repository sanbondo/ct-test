draw_set_font(Font1);
draw_set_color(c_white);
draw_set_alpha(1);
draw_set_halign(fa_left);

var cx = floor(grid_x);
var cy = floor(grid_y);
var t = global.BattleRuntime.board.analysis.threatMap;
if (t.data[cx][cy].threatened) {
	var ids = t.data[cx][cy].threateningEnemyInstanceIds;
	for (var i=0; i<array_length(ids); i++) {		
		var en = global.BattleRuntime.units.get(ids[i]);
		var art = en.artId;
		var p1 = iso_to_screen_elev(cx, cy, grid_h);
		var p2 = iso_to_screen_elev(art.grid_x, art.grid_y, art.grid_h);
		draw_line(p1.x * ISO_SCALE, p1.y * ISO_SCALE, p2.x * ISO_SCALE, p2.y * ISO_SCALE);
	}
}

if (gamepad_button_check(0, gp_face4)) {
	if (t.data[cx][cy].threatened_for_other) {
		var ids = t.data[cx][cy].threateningOtherEnemyInstanceIds;
		var candidateIds = t.data[cx][cy].threateningOtherCandidateIds;
		for (var i=0; i<array_length(ids); i++) {		
			var en = global.BattleRuntime.units.get(ids[i]);
			var candidate = global.BattleRuntime.units.get(candidateIds[i]);
			var art = en.artId;
			var candidateArt = candidate.artId;
			var p1 = iso_to_screen_elev(candidateArt.grid_x, candidateArt.grid_y, candidateArt.grid_h);
			var p2 = iso_to_screen_elev(art.grid_x, art.grid_y, art.grid_h);
			draw_line(p1.x * ISO_SCALE, p1.y * ISO_SCALE, p2.x * ISO_SCALE, p2.y * ISO_SCALE);
		}
	}
}

exit;
var vx = camera_get_view_x(oIso._camera);
var vy = camera_get_view_y(oIso._camera);
draw_text(vx + 10, vy + 10, string("Cursor x: {0}", x * ISO_SCALE));
draw_text(vx + 10, vy + 30, string("Cursor y: {0}", y * ISO_SCALE));
draw_text(vx + 10, vy + 50, string("Cursor h: {0}", grid_h));
draw_text(vx + 10, vy + 70, string("View x  : {0}, {1}", vx, vx + camera_get_view_width(oIso._camera)));
draw_text(vx + 10, vy + 90, string("View y  : {0}, {1}", vy, vy + camera_get_view_height(oIso._camera)));