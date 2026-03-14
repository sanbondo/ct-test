// ---------------------------
// PLAYER TURN
// ---------------------------

function PhasePlayerTurn(_actor_id) : PhaseBase("PLAYER_TURN") constructor {
    actor_id = _actor_id;
	
	hover_actor_id = undefined;
	focus_actor_id = actor_id;
	
	req_end_turn = false;
	
	// Phase enter
	_enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);

        base_layers = [
            new LayerDebugText("p1", "PLAYER TURN actor=" + string(actor_id), 20, 20),
            new LayerDebugText("p2", "G:GlobalMenu  T:TurnOrder  B:Cancel (mode switch)", 20, 40),
            new LayerDebugText("p3", "Mode=", 20, 60),
			new LayerStatusWindow(),
        ];

        // モック：1手番の処理をactionで表現（ここでは待つだけ）
        //push_action(ctrl, ctx, new ActionWait(230));
		//push_action(ctrl, ctx, new ActionShowUnitMenu());
		
		push_action(ctrl, ctx, new ActionPlayerTurnRoot(actor_id));
    };
	
	// 現在のトップルート名
    _route_name = function() {
        var r = ui.peek_route();
        if (is_undefined(r)) return "(none)";
        return r.name;
    };

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);
		
		focus_actor_id = !is_undefined(hover_actor_id) ? hover_actor_id : actor_id;

        base_layers[2].text = "TopRoute=" + string(_route_name());

        // CHANGE: 手番終了はここだけで確定
        if (req_end_turn) {
            req_end_turn = false;

            // turn_count更新など
            ctx.turn_count += 1;

            is_done = true;
            result = "resume";
        }
    };
}