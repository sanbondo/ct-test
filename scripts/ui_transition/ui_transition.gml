function UITweenResult(_x, _y, _a, _sx, _sy) constructor {
    x = _x; y = _y; a = _a; sx = _sx; sy = _sy;
}


function UITransitionBase() constructor {
    t = 0; // 0..1
    dur = 10; // frames
    mode = "enter"; // enter/exit

    start_enter = function() { mode = "enter"; t = 0; };
    start_exit  = function() { mode = "exit";  t = 1; };

    step = function() {
        var dt = 1 / max(1, dur);
        if (mode == "enter") t = min(1, t + dt);
        else                 t = max(0, t - dt);
    };

    // u(0..1) -> 0..1
	if (!variable_global_exists("Ease")) {
		ui_easing_init();
	}
	ease_fn = global.Ease.outElastic;
	
    ease = function(_u) { return ease_fn(_u); }; // smoothstep

    // base rect -> transformed (x,y,alpha,scale)
    eval = function(_base_x, _base_y) {
        var u = ease(t);
        return new UITweenResult(_base_x, _base_y, 1, 1, 1);
    };

    is_finished_enter = function() { return (mode == "enter" && t >= 1); };
    is_finished_exit  = function() { return (mode == "exit"  && t <= 0); };
}


function UITransitionSlide(_from_x, _from_y, _to_x, _to_y, _dur) : UITransitionBase() constructor {
    from_x = _from_x; from_y = _from_y;
    to_x   = _to_x;   to_y   = _to_y;
    dur    = _dur;
	
	eval = function(_base_x, _base_y) {
        var u = ease(t);
		if (mode == "exit") u = 1 - u;
	
        var x1 = lerp(from_x, to_x, u);
        var y1 = lerp(from_y, to_y, u);
        return new UITweenResult(x1, y1, 1, 1, 1);
    };
}


function UITransitionFade(_dur) : UITransitionBase() constructor {
    dur = _dur;

    eval = function(_base_x, _base_y) {
        var u = ease(t);
		//if (mode == "exit") u = 1 - u;
        return new UITweenResult(_base_x, _base_y, u, 1, 1);
    };
}

/// =========================================================
/// Composite: Slide + Fade
/// - position comes from slide
/// - alpha multiplies fade
/// =========================================================
function UITransitionSlideFade(_from_x, _from_y, _to_x, _to_y, _dur) : UITransitionBase() constructor {
    dur = _dur;

    slide = new UITransitionSlide(_from_x, _from_y, _to_x, _to_y, _dur);
    fade  = new UITransitionFade(_dur);

    start_enter = function() {
        mode = "enter"; t = 0;
        slide.start_enter();
        fade.start_enter();
    };

    start_exit = function() {
        mode = "exit"; t = 1;
        slide.start_exit();
        fade.start_exit();
    };

    step = function() {
        // base t for finish checks (optional)
        var dt = 1 / max(1, dur);
        if (mode == "enter") t = min(1, t + dt);
        else                 t = max(0, t - dt);

        // keep children in sync
        slide.mode = mode; slide.dur = dur; slide.t = t;
        fade.mode  = mode; fade.dur  = dur; fade.t  = t;
        // or: slide.step(); fade.step(); でもOK（ただしt同期がズレる可能性ある）
    };

    eval = function(_base_x, _base_y) {
        var r_pos = slide.eval(_base_x, _base_y);
        var r_fad = fade.eval(_base_x, _base_y);

        // alpha is fade's alpha, pos is slide's
        return new UITweenResult(r_pos.x, r_pos.y, r_fad.a, 1, 1);
    };
}


function UITransitionScale(_from_s, _to_s, _dur) : UITransitionBase() constructor {
    from_s = _from_s;
    to_s   = _to_s;
    dur    = _dur;

    eval = function(_base_x, _base_y) {
        var u = ease(t);
        if (mode == "exit") u = 1 - u; // ★scaleは反転必要（from->to を逆再生するため）

        var s = lerp(from_s, to_s, u);
        return new UITweenResult(_base_x, _base_y, 1, s, s);
    };
}


function UITransitionComposite(_list, _dur) : UITransitionBase() constructor {
    list = _list; // [tr1, tr2, ...]
    dur  = _dur;

    start_enter = function() {
        mode = "enter"; t = 0;
        var n = array_length(list);
        for (var i=0; i<n; i++) { list[i].start_enter(); }
    };

    start_exit = function() {
        mode = "exit"; t = 1;
        var n = array_length(list);
        for (var i=0; i<n; i++) { list[i].start_exit(); }
    };

    step = function() {
        // 親tを進める
        var dt = 1 / max(1, dur);
        if (mode == "enter") t = min(1, t + dt);
        else                 t = max(0, t - dt);

        // 子に同期（重要：t/mode/dur を揃える）
        var n = array_length(list);
        for (var i=0; i<n; i++) {
            list[i].mode = mode;
            list[i].dur  = dur;
            list[i].t    = t;
        }
    };

    eval = function(_base_x, _base_y) {
        var current_x = _base_x, current_y = _base_y;
        var a = 1, sx = 1, sy = 1;

        var n = array_length(list);
        for (var i=0; i<n; i++) {
            var r = list[i].eval(current_x, current_y);

            current_x = r.x; current_y = r.y;

            // alpha/scale：乗算合成
            a  *= r.a;
            sx *= r.sx;
            sy *= r.sy;
        }

        return new UITweenResult(current_x, current_y, a, sx, sy);
    };
}