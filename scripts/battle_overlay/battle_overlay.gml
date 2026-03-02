function OverlaySlideDialog(_title, _body) : UIOverlayBase("OverlaySlideDialog") constructor {
    title = _title;
    body  = _body;

    w = 240; h = 100;
    
	var gw = display_get_gui_width();
	
	var x_on  = gw - 660;
	var x_off = gw;
	var y_on  = 40;
	
	x = x_on;
	y = y_on;

    //tr_enter = new UITransitionSlideFade(x_off, y_on, x_on, y_on, 30);
    //tr_exit  = new UITransitionSlideFade(x_on, y_on, x_off, y_on, 30);
	//tr_enter = new UITransitionFade(110);
    //tr_exit  = new UITransitionFade(110);
	tr_enter = new UITransitionComposite([
	    new UITransitionFade(18),
	    new UITransitionScale(0.192, 1.0, 18),
		new UITransitionSlide(x_off, y_on, x_on, y_on, 18),
	], 18);

	// exit（逆方向）：SlideとScaleは反転して動く。Fadeは反転しない（t減るので勝手に下がる）
	tr_exit = new UITransitionComposite([
	    new UITransitionFade(18),
	    new UITransitionScale(1.0, 0.192, 18),
		new UITransitionSlide(x_on, y_on, x_off, y_on, 18),
	], 18);

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (state == "idle") {
            if (keyboard_check_pressed(vk_space)) {
                request_close("closed");
            }
        }
    };

    draw_content = function(_x, _y, _w, _h) {
		var a0 = draw_get_alpha();
		
        draw_set_alpha(a0 * 0.85);
        draw_rectangle(_x, _y, _x + _w, _y + _h, false);
        draw_set_alpha(a0 * 1);

        draw_text(_x + 10, _y + 10, title);
        draw_text(_x + 10, _y + 35, body);
        draw_text(_x + 10, _y + 75, "(SPACE to close)");
    };
}


// 横からシュッのモック（矩形+テキスト）
function OverlaySlideDialogOld(_title, _body) : OverlayBase("OverlaySlideDialog") constructor {
    title = _title;
    body  = _body;

    // 0..1
    t = 0;
    state = "enter"; // enter / idle / leave

    // 位置
    x_off = display_get_gui_width();        // 右外
    x_on  = display_get_gui_width() - 260;  // 画面内
    y     = 40;
    w     = 240;
    h     = 100;

    _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        t = 0;
        state = "enter";
        is_done = false;
        result = "";
    };

    // 簡易イージング
    _ease = function(_u) {
        // smoothstep
        return _u * _u * (3 - 2 * _u);
    };

    update = function(ctrl, ctx) {
        // 入り
        if (state == "enter") {
            t = min(1, t + 0.12);
            if (t >= 1) state = "idle";
        }
        // 出
        else if (state == "leave") {
            t = max(0, t - 0.12);
            if (t <= 0) {
                is_done = true;
                result = "closed";
            }
        }

        // 入力：スペースで閉じる
        if (state == "idle") {
            if (keyboard_check_pressed(vk_space)) {
                state = "leave";
            }
        }
    };

    draw = function(ctrl, ctx) {
        var u = _ease(t);
        var x1 = lerp(x_off, x_on, u);

        draw_set_alpha(0.85);
        draw_rectangle(x1, y, x1 + w, y + h, false);
        draw_set_alpha(1);

        draw_text(x1 + 10, y + 10, title);
        draw_text(x1 + 10, y + 35, body);
        draw_text(x1 + 10, y + 75, "(SPACE to close)");
    };
}