// Optional selection ring
if (selected) {
    draw_set_color(c_aqua);
    draw_set_alpha(0.55);
	draw_iso_tile(x, y, grid_h, c_aqua, 0.55);
}

// Draw sprite normally (origin at feet recommended)
draw_sprite_ext_scaled(sprite_index, image_index, x, y - grid_h * TILE_H / 2, image_xscale, image_yscale, image_angle, c_white, image_alpha);

/*
if (gamepad_button_check(0, gp_face4)) {
    if (!is_undefined(parentUnit)) {
        if (parentUnit.team == TEAM_ENEMY) {
            /// @type { Struct.EnemyRuntime }
            var unit = parentUnit;
            if (!is_undefined(unit.targetInstanceId) && unit.targetInstanceId != noone) {
                var target = global.BattleRuntime.units.get(unit.targetInstanceId);
                show_debug_message("Drawing line from {0} (2) to {1}", unit.unitId, target.unitId, unit.instanceId);
                var p1 = iso_to_screen_elev(grid_x, grid_y, grid_h);
                var p2 = iso_to_screen_elev(target.artId.grid_x, target.artId.grid_y, target.artId.grid_h);
                draw_line(p1.x * ISO_SCALE, p1.y * ISO_SCALE, p2.x * ISO_SCALE, p2.y * ISO_SCALE);
            }
        }
    }
}
*/