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
	var bx = vx + camera_get_view_width(camera);
	var by = vy + camera_get_view_height(camera);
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


// --- Easing helpers (small set; add more as needed) ---
function iso_ease_linear(t) { return t; }
function iso_ease_out_quad(t) { return 1 - (1 - t) * (1 - t); }
function iso_ease_in_out_cubic(t) {
	if (t < 0.5) return 4 * t * t * t;
	var f = ((2 * t) - 2);
	return 0.5 * f * f * f + 1;
}

function iso_camera_choose_ease(name, t) {
	switch (string_lower(name)) {
		case "out_quad": return iso_ease_out_quad(t);
		case "in_out_cubic": return iso_ease_in_out_cubic(t);
		case "linear":
		default: return iso_ease_linear(t);
	}
}

// Initialize transitions container (if not present)
if (!variable_global_exists("iso_camera_transitions")) global.iso_camera_transitions = [];

// Pan camera to a world position (vx,vy = center) over duration (seconds) using easing name
function iso_camera_pan_to_world(camera, vx, vy, duration, ease_name) {
	if (is_undefined(duration) || duration <= 0) {
		// instant set
		iso_camera_set_position(camera, vx, vy, 0);
		return;
	}
	if (!variable_global_exists("iso_camera_transitions")) global.iso_camera_transitions = [];

	var start_x = camera_get_view_x(camera) + camera_get_view_width(camera) * 0.5;
	var start_y = camera_get_view_y(camera) + camera_get_view_height(camera) * 0.5;

	var t = {
		camera: camera,
		start_x: start_x,
		start_y: start_y,
		target_x: vx,
		target_y: vy,
		elapsed: 0,
		duration: max(0.001, duration),
		ease: (is_undefined(ease_name) ? "linear" : ease_name)
	};
	array_push(global.iso_camera_transitions, t);
}

// Pan camera to a grid cell (i,j) with elevation h (tile elevation units), duration in seconds
function iso_camera_pan_to_grid(camera, gi, gj, h, duration, ease_name) {
	// Convert grid to world/screen coordinates using existing helper
	var p = iso_to_screen_elev(gi, gj, h, TILE_H / 2);
	iso_camera_pan_to_world(camera, p.x, p.y, duration, ease_name);
}

// Update transitions; call this from your Step event (e.g., oIso.Step)
function iso_camera_update(dt) {
	if (!variable_global_exists("iso_camera_transitions")) return;
	// dt optional: seconds elapsed since last call; if omitted, assume room_speed based
	var delta = 0;
	if (is_undefined(dt)) {
		delta = 1 / room_speed;
	} else {
		delta = dt;
	}

	var i = 0;
	while (i < array_length(global.iso_camera_transitions)) {
		var tr = global.iso_camera_transitions[i];
		tr.elapsed += delta;
		var p = clamp(tr.elapsed / tr.duration, 0, 1);
		var e = iso_camera_choose_ease(tr.ease, p);
		var cx = lerp(tr.start_x, tr.target_x, e);
		var cy = lerp(tr.start_y, tr.target_y, e);
		// set camera center
		iso_camera_set_position(tr.camera, cx, cy, 0);

		if (p >= 1) {
			// remove finished transition
			// swap-pop
			var last = array_length(global.iso_camera_transitions) - 1;
			global.iso_camera_transitions[i] = global.iso_camera_transitions[last];
			array_delete(global.iso_camera_transitions, last, 1);
			// don't increment i; process swapped element next
		} else {
			i += 1;
		}
	}
}
