function iso_camera_create () {
	// Get window size
	var vw = display_get_width();
	var vh = display_get_height();

	// --- Screen viewport size ---
	var vpw = view_get_wport(2);
	var vph = view_get_hport(2);

	// --- Desired zoom factor ---
	var zoom = 2 / ISO_SCALE;

	// --- Compute camera view size (world units) ---
	var vw = vpw / zoom;
	var vh = vph / zoom;

	// --- Create camera ---
	view_enabled = true;
	var camera = camera_create_view(0, 0, vw, vh, 0, -1, -1, vpw, vph);
	view_set_camera(2, camera);

	// --- Center world (0,0) in screen ---
	camera_set_view_pos(camera, -vw * 0.5, -vh * 0.25);
	
	return camera;
}


function iso_camera_set_position (camera, vx, vy, h) {
	var vpw = view_get_wport(2);
	var vph = view_get_hport(2);
	
	vy -= h * TILE_H / 2;

	// --- Desired zoom factor ---
	var zoom = 2 / ISO_SCALE;

	// --- Compute camera view size (world units) ---
	var vw = vpw / zoom;
	var vh = vph / zoom;
	
	camera_set_view_pos(camera, vx - vw / 2, vy - vh / 2);
}


function iso_camera_follow_cursor (camera, cx, cy, dx, dy) {
	var vx = camera_get_view_x(camera);
	var vy = camera_get_view_y(camera);
	var bx = vx + camera_get_view_width(_camera);
	var by = vy + camera_get_view_height(_camera);
	var dvx = 0;
	var dvy = 0;
		
	if (cy * ISO_SCALE > by - SCREEN_MARGIN_Y || cy* ISO_SCALE < vy + SCREEN_MARGIN_Y) {
		dvy = ISO_SCALE * dy;
	}
		
	if (cx* ISO_SCALE > bx - SCREEN_MARGIN_X || cx* ISO_SCALE < vx + SCREEN_MARGIN_X) {
		dvx = ISO_SCALE * dx;
	}
		
	if (dvx != 0 || dvy != 0) {
		camera_set_view_pos(camera, vx + dvx, vy + dvy);
	}
}