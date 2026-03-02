function OverlayGlobalMenu() : UIOverlayBase("OverlayGlobalMenu") constructor {
    w = 520; h = 340;

    var gw = display_get_gui_width();
    var gh = display_get_gui_height();

    x = floor((gw - w) * 0.5);
    y = floor((gh - h) * 0.5);

    blocks_input = true;
    alpha_mul = 1;

    // 背景暗転用
    dim = 0.0;

    // enter: 上から + Fade + Scale(ちょい小→等倍)
    var x_on = x;
    var y_on = y;
    var y_off = -h - 20;

    tr_enter = new UITransitionComposite([
        new UITransitionSlide(x_on, y_off, x_on, y_on, 16),
        new UITransitionFade(16),
        new UITransitionScale(0.96, 1.00, 16)
    ], 16);
    tr_enter.ease_fn = global.Ease.outBack;
    tr_enter.ease_param = 1.15;

    // exit: 上へ戻す + Fade out + Scale(等倍→ちょい小)
    tr_exit = new UITransitionComposite([
        new UITransitionSlide(x_on, y_on, x_on, y_off, 12),
        new UITransitionFade(12),
        new UITransitionScale(1.00, 0.96, 12)
    ], 12);

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        // 暗転（enter/exitに同期して雰囲気作り）
        // tは各Transitionが持ってるので、stateで適当に追従させる例
        if (state == "enter") dim = min(0.55, dim + 0.06);
        else if (state == "exit") dim = max(0.0, dim - 0.08);
        else dim = 0.55;

        if (state == "idle") {
            if (keyboard_check_pressed(vk_escape)) request_close("cancel");
			if (keyboard_check_pressed(vk_anykey)) {
				show_debug_message("WTF");
			}
        }
    };

    draw = function(ctrl, ctx) {
        // まず暗転（alphaはここで完結させる）
        draw_set_alpha(dim);
        draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
        draw_set_alpha(1);

        // メニュー本体（UIOverlayBaseのdrawを使う）
        _super_draw(ctrl, ctx);
    };

    draw_content = function(_x, _y, _w, _h) {
        // 注意：alphaは上書きしない（必要なら draw_get_alpha() 乗算）
		draw_set_color(c_white);
        draw_rectangle(_x, _y, _x + _w, _y + _h, false);

		draw_set_color(c_black);
        draw_text(_x + 20, _y + 20, "PAUSE MENU");
        draw_text(_x + 20, _y + 70, "- Resume  (ESC)");
        draw_text(_x + 20, _y + 100, "- Settings");
        draw_text(_x + 20, _y + 130, "- Quit");
    };
}


function OverlayUnitMenu(_actor_id) : UIOverlayBase("OverlayUnitMenu") constructor {
    items = ["Attack", "Skill", "Wait"];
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
            if (keyboard_check_pressed(vk_escape)) request_close("cancel");

            if (keyboard_check_pressed(vk_up))   sel = max(0, sel - 1);
            if (keyboard_check_pressed(vk_down)) sel = min(array_length(items)-1, sel + 1);

            if (keyboard_check_pressed(vk_enter) || keyboard_check_pressed(vk_space)) {
                result = items[sel];
                request_close("ok");
            }
			
			// open global menu
			if (keyboard_check_pressed(vk_alt)) {
				var phase = ctrl.peek_phase();
				phase.push_overlay(ctrl, ctx, new OverlayGlobalMenu());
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