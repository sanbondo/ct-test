function OverlayUnitMenu(_actor_id) : UIOverlayBase("OverlayUnitMenu") constructor {
    items = ["Move", "Attack", "Skill", "Wait"];
	var _ux = 1000;
	var _uy = 100;

    w = 220;
    h = 40 + array_length(items) * 26;

    // ユニット位置（GUI座標想定）に吸着
    // 右側に出す：ユニットの少し右上
    var pad = 12;
    x = _ux + 28;
    y = _uy - 10;

    // 画面外に出ないようにクランプ（最低限）
    var gw = display_get_gui_width();
    var gh = display_get_gui_height();
    x = clamp(x, pad, gw - w - pad);
    y = clamp(y, pad, gh - h - pad);

    blocks_input = true;

    // enter: 右からスッ + Fade + Scale(小→等倍)
    var x_on  = x;
    var x_off = x + 40; // “右から”感（固定+40px）
    var y_on  = y;

    tr_enter = new UITransitionComposite([
        new UITransitionSlide(x_off, y_on, x_on, y_on, 10),
        new UITransitionFade(10),
        new UITransitionScale(0.92, 1.00, 10)
    ], 10);
    tr_enter.ease_fn = global.Ease.outBack;
    tr_enter.ease_param = 1.10;

    // exit: 右へ戻して消える
    tr_exit = new UITransitionComposite([
        new UITransitionSlide(x_on, y_on, x_off, y_on, 8),
        new UITransitionFade(8),
        new UITransitionScale(1.00, 0.92, 8)
    ], 8);

    sel = 0;

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (state == "idle") {
            if (keyboard_check_pressed(vk_up) || gamepad_button_check_pressed(0, gp_padu))   sel = max(0, sel - 1);
            if (keyboard_check_pressed(vk_down) || gamepad_button_check_pressed(0, gp_padd)) sel = min(array_length(items)-1, sel + 1);

            if (keyboard_check_pressed(vk_enter) || gamepad_button_check_pressed(0, gp_face2)) {
                has_result = true;
				result_kind = "ok";
				result_value = items[sel];
            }
			else if (gamepad_button_check_pressed(0, gp_face1)) {
				has_result = true;
				result_kind = "cancel";
			}
        }
    };

    draw_content = function(_x, _y, _w, _h) {
		draw_set_color(c_white);
        draw_rectangle(_x, _y, _x + _w, _y + _h, false);

		draw_set_color(c_black);
        draw_text(_x + 12, _y + 10, "COMMAND");

        var yy = _y + 40;
        for (var i = 0; i < array_length(items); i++) {
            if (i == sel) {
                draw_rectangle(_x + 8, yy - 2, _x + _w - 8, yy + 20, false);
            }
            draw_text(_x + 14, yy, items[i]);
            yy += 26;
        }
    };
}


function world_to_gui_pos(camera, world_x, world_y, view_index) {
	if (is_undefined(view_index)) view_index = 2; // same view index used by iso_camera_create
	var vx = camera_get_view_x(camera);
	var vy = camera_get_view_y(camera);
	var vw = camera_get_view_width(camera);
	var vh = camera_get_view_height(camera);
	var vpw = view_get_wport(view_index);
	var vph = view_get_hport(view_index);
	var vpx = view_get_xport(view_index);
	var vpy = view_get_yport(view_index);
	var nx = (world_x - vx) / vw;
	var ny = (world_y - vy) / vh;
	var sx = vpx + nx * vpw;
	var sy = vpy + ny * vph;
	return { X: sx, Y: sy };
}