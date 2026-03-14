function OverlayBoardSelectAdaptor(_options) : OverlayBase("OverlayBoardSelectAdaptor") constructor {
    blocks_input = true;
	options = _options;
	
	selectState = new BoardSelectState();

    // Routeがpushされた瞬間に呼ばれる
    _enter = function(ctrl, ctx) {
        // 開く
        //obj_turn_ui_controller.status_mode = true; // 可能なら obj_turn_ui_controller.open()
    };

    update = function(ctrl, ctx) {
		var phase = ctrl.peek_phase();
        var inst = global.BattleRuntime.board.get_unit_at(oCursor.grid_x, oCursor.grid_y);
		if (inst != noone) {
			phase.hover_actor_id = inst;
		}
		
		if (gamepad_button_check_pressed(0, gp_face2)) {
			has_result = true;
			result_kind = "ok";
			result_value = string("{0}, {1}", oCursor.grid_x, oCursor.grid_y);
			phase.input_consumed = true;
		}
		else if (gamepad_button_check_pressed(0, gp_face1)) {
			has_result = true;
			result_kind = "cancel";
			phase.input_consumed = true;
		}
		else if (gamepad_button_check_pressed(0, gp_start)) {
			has_result = true;
			result_kind = "open_global";
			phase.input_consumed = true;
		}
    };

    _exit = function(ctrl, ctx) {
        // hoverクリア（気持ちよく）
        var phase = ctrl.peek_phase();
        if (!is_undefined(phase)) phase.hover_actor_id = undefined;

        //obj_board_controller.exit_select();
    };

    draw = function(ctrl, ctx) {
        // 描画は controller がやるならここでは何もしない
        // controller.draw_gui() をここで呼ぶ設計でもいいが、
        // 基本は controller の Draw GUI イベントで描く方が自然
    };
}


function BoardSelectState () constructor {
	active = false;
	selectMode = "cell";
	origin = undefined;
	highlightCells = [];
	cursor = { gridX: 0, gridY: 0 };
	hoverId = undefined;
	hasResult = false;
	resultKind = "";
	resultValue = undefined;
	
	enter_select = function(_active, _selectMode, _origin, _highlightCells) {
		active = _active;
		selectMode = _selectMode;
		origin = _origin;
		highlightCells = _highlightCells;
	}
	
	exit_select = function() {
		actiev = false;
		highlightCells = [];
		hasResult = false;
	}
	
	result_value = function() {
		hasResult = false;
		return resultValue;
	}
};



