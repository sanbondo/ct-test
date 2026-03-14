function ActionBoard(_actor_id) : ActionBase("ActionBoard") constructor {
    actor_id = _actor_id;
	actor = global.BattleRuntime.units.get(actor_id);
	
	_enter = function(ctrl, ctx, phase) {
		phase.ui.push_route(
            ctrl, ctx,
            "BOARD",
            new OverlayBoardSelectAdaptor(),
            { underlay: "hide", cancel: "delegate" }
        );
		oCursor.status = e__Cursor_Status.Active;
		_super_enter(ctrl, ctx, phase);
	}
	
	update = function(ctrl, ctx, phase) {
		var route = phase.ui.peek_route();
		
		if (route.name == "BOARD") {
			if (route.done) {
				if (route.result_kind == "cancel") {
					is_done = true;
				}
				else if (route.result_kind == "select_unit") {
				}
				else if (route.result_kind == "select_map") {
				}
				else if (route.result_kind == "open_global") {
					phase.ui.push_route(
		                ctrl, ctx,
		                "GLOBAL",
		                new OverlayGlobalMenu(),
		                { underlay: "suspend", cancel: "delegate" }
		            );
					route.done = false;
					route.has_result = false;
				}
			}
		}
		else if (route.name == "GLOBAL") {
			if (route.done) {
				phase.ui.pop_route();
			}
		}
	}
	
	_exit = function(ctrl, ctx, phase) {
		oCursor.status = e__Cursor_Status.Inactive;
		oCursor.jump_to(actor.gridX, actor.gridY);
		show_debug_message("POPPING ACTIONBOARD...");
		phase.ui.pop_route(ctrl, ctx);
		
		_super_exit(ctrl, ctx, phase);
	}
}