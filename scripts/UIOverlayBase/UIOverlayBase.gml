function UIOverlayBase(_name) : OverlayBase(_name) constructor {
    // UI共通
    x = 0; y = 0; w = 100; h = 100;
    anchor = "tl"; // "tl","tr","bl","br","c" など
    alpha_mul = 1;

    // enter/exit を分ける（同じでもOK）
    tr_enter = new UITransitionFade(8);
    tr_exit  = new UITransitionFade(8);

    state = "enter"; // enter/idle/exit
	name = _name;

    _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        state = "enter";
        is_done = false;
        result = "";
        tr_enter.start_enter();
    };

    request_close = function(_reason) {
        if (state != "exit") {
            state = "exit";
            result = _reason;
            tr_exit.start_exit();
        }
    };

    _super_update = function(ctrl, ctx) {
        if (state == "enter") {
            tr_enter.step();
            if (tr_enter.is_finished_enter()) state = "idle";
        }
        else if (state == "exit") {
            tr_exit.step();
            if (tr_exit.is_finished_exit()) is_done = true;
        }
    };

    // 派生側が中身だけ描く
    draw_content = function(_x, _y, _w, _h) {
        // override 前提
    };

    draw = function(ctrl, ctx) {
	    var base_x = x;
	    var base_y = y;

	    var r;
	    if (state == "enter") r = tr_enter.eval(base_x, base_y);
	    else if (state == "exit") r = tr_exit.eval(base_x, base_y);
	    else r = new UITweenResult(base_x, base_y, 1, 1, 1);

	    var a = clamp(r.a * alpha_mul, 0, 1);

	    // center pivot for scaling
	    var cx = r.x + w * 0.5;
	    var cy = r.y + h * 0.5;

	    draw_set_alpha(a);

	    // transform: translate to center, scale, translate back
	    draw_set_transform_like(cx, cy, r.sx, r.sy, 0);

	    // draw_content は “変換後座標系”で描くので、中心基準に合わせてオフセット
	    draw_content(r.x - cx, r.y - cy, w, h);

		// reset to default
	    draw_reset_transform_like();
	    draw_set_alpha(1);
		draw_set_color(c_white);
	};
	
	_super_draw = method(self, draw);
}