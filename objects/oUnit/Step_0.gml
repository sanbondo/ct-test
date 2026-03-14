// Keep depth tied to visual y
depth = -1000 - iso_draw_get_depth(grid_x, grid_y) - 2;

if (gamepad_button_check_pressed(0, gp_face1) && false) {
	sprite_index0 = sprite_index;
	image_speed0 = image_speed;
		sprite_index = Sprite7;
		image_speed = 0.35;
}
else if (sprite_index == Sprite7 && image_index >= image_number - 1) {
	sprite_index = sprite_index0;
	image_speed = image_speed0;
}

exit;
// Move towards target if needed
if (point_distance(x, y, tx, ty) > 0.1) {
    var dir = point_direction(x, y, tx, ty);
    var step = min(move_speed, point_distance(x, y, tx, ty));
    x += lengthdir_x(step, dir);
    y += lengthdir_y(step, dir);
}

