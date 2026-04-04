function OverlayAbilityList(_actorId) : UIOverlayBase("OverlayAbilityList") constructor {
    actorId = _actorId;

    /// @type { Struct.PlayerRuntime }
    actor = global.BattleRuntime.units.get(actorId);
    items = actor.currentStats.abilities;
	var _ux = 900;
	var _uy = 200;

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
    var x_off = x + 400; // “右から”感（固定+40px）
    var y_on  = y;

    tr_enter = new UITransitionComposite([
        new UITransitionSlide(x_off, y_on, x_on, y_on, 15),
        //new UITransitionFade(15),
        //new UITransitionScale(0.92, 1.00, 15)
    ], 15);
    tr_enter.ease_fn = global.Ease.outBack;
    tr_enter.ease_param = 10.8;

    // exit: 右へ戻して消える
    tr_exit = new UITransitionComposite([
        new UITransitionSlide(x_on, y_on, x_off, y_on, 8),
        //new UITransitionFade(8),
        //new UITransitionScale(1.00, 0.92, 8)
    ], 8);

    sel = 0;

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (state == "idle") {
            if (gamepad_button_check_pressed(0, gp_padu))   sel = max(0, sel - 1);
            if (gamepad_button_check_pressed(0, gp_padd)) sel = min(array_length(items)-1, sel + 1);

            if (gamepad_button_check_pressed(0, gp_face2)) {
                has_result = true;
				result_kind = "ability";
				result_value = items[sel];
            }
			else if (gamepad_button_check_pressed(0, gp_face1)) {
				has_result = true;
				result_kind = "cancel";
			}
        }
    };

    draw_content = function(_x, _y, _w, _h) {
        /// @type { Struct.AbilityMasterDB }
        var masterDB = global.AbilityMasterDB;

		draw_set_color(c_white);
        draw_rectangle(_x, _y, _x + _w, _y + _h, false);
        draw_rectangle_color(_x, _y, _x + _w, _y + _h, c_gray, c_gray, c_gray, c_gray, true);

		draw_set_color(c_black);
        draw_text(_x + 12, _y + 10, "ABILITIES");

        var yy = _y + 40;
        for (var i = 0; i < array_length(items); i++) {
            var abilityId = items[i];

            /// @type { Struct.Ability }
            var ability = masterDB.get(abilityId);

            if (i == sel) {
                draw_rectangle(_x + 8, yy - 2, _x + _w - 8, yy + 20, false);
                draw_set_color(c_white);
            }
            else {
                draw_set_color(c_black);
            }
            draw_text(_x + 14, yy, ability.name);
            yy += 26;
        }
    };
}


