// ---------------------------
// Action (進行手順：途中再開したい)
// ---------------------------
function ActionBase(_name) constructor {
    name = _name;
    is_done = false;
    result = "";

    _super_enter = function(ctrl, ctx, phase) { LOG("Action ENTER: " + name); };
    _super_exit  = function(ctrl, ctx, phase) { LOG("Action EXIT : " + name); };

    _super_update = function(ctrl, ctx, phase) {
        // デフォルトは即終了
        LOG("Action UPDATE: " + name + " (default done)");
        is_done = true;
        result = "done";
    };
}


// 待つだけ（nフレーム）
function ActionWait(_frames) : ActionBase("ActionWait") constructor {
    frames = _frames;
    left = frames;

    _enter = function(ctrl, ctx, phase) {
        _super_enter(ctrl, ctx, phase);
        left = frames;
    };
	
	_exit = _super_exit;

    update = function(ctrl, ctx, phase) {
        left -= 1;
        if (left <= 0) {
            is_done = true;
            result = "done";
        }
    };
}


function ActionShowOverlaySlideDialog(_title, _body) : ActionBase("ActionShowOverlaySlideDialog") constructor {
	title = _title;
	body = _body;
	
	_enter = function(ctrl, ctx, phase) {
        _super_enter(ctrl, ctx, phase);
        
		phase.push_overlay(
			ctrl,
			ctx,
			new OverlaySlideDialog(title, body)
		);
    };
	
	update = _super_update;
	
	_exit = _super_exit;
}


