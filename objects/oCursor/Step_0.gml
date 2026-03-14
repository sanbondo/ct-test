var gp = 0;

depth = -1000 - iso_draw_get_depth(grid_x, grid_y) - 1;

// Left stick
var sx = gamepad_axis_value(gp, gp_axislh);
var sy = gamepad_axis_value(gp, gp_axislv);

// D-pad override (digital feel)
var d_up    = gamepad_button_check(gp, gp_padu);
var d_down  = gamepad_button_check(gp, gp_padd);
var d_left  = gamepad_button_check(gp, gp_padl);
var d_right = gamepad_button_check(gp, gp_padr);
if (d_up || d_down || d_left || d_right) {
    sx = (d_right ? 1 : 0) + (d_left ? -1 : 0);
    sy = (d_down ? 1 : 0) + (d_up   ? -1 : 0);
}

var step_size = 5 * (1 + gamepad_button_check(gp, gp_face3));

step_size = (gp_step > 0) ? gp_step : step_size;

if (status == e__Cursor_Status.Active) {
	if (d_up && grid_y > 0) {
		gp_di = grid_x;
		gp_dj = grid_y- 1;
	}
	else if (d_down && grid_y < oIso._MapH - 1) {
		gp_di = grid_x;
		gp_dj = grid_y+1;
	}
	else if (d_left && grid_x > 0) {
		gp_di = grid_x - 1;
		gp_dj = grid_y;
	}
	else if (d_right && grid_x < oIso._MapW - 1) {
		gp_di = grid_x + 1;
		gp_dj = grid_y;
	}

	if (gp_di != -1 || gp_dj != -1) {
		if (oIso.move_unit(self, gp_di, gp_dj, step_size)) {
			gp_di = -1; gp_dj = -1; gp_step = -1;
		}
	}
}
