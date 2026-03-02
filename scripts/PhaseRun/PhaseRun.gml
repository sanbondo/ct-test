// ---------------------------
// RUN: 次行動者決定
// ---------------------------
function PhaseRun() : PhaseBase("RUN") constructor {
    can_accept_input = false;

   _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        base_layers = [
            new LayerDebugText("run_text", "RUN: selecting next actor ...", 20, 20)
        ];
		
		//push_overlay(ctrl, ctx, new OverlaySlideDialog("Run Mock", "Press to continue."));
		push_action(ctrl, ctx, new ActionWait(20));
    };

    update = function(ctrl, ctx) {
        // 終局（デバッグ）
		/*
        if (ctx.turn_count >= ctx.max_turn || ctx.end_reason != "") {
            is_done = true;
            result = "to_teardown";
            return;
        }
		*/
		
		_super_update(ctrl, ctx);

		if (is_done) {
	        var entry = ctrl.turn_manager.get_next_entry(ctx);
	        LOG("RUN -> next=" + entry.KIND);

			if (entry.KIND == "UNIT") {
				if (entry.TEAM == "ALLY") result = "push_player";
				else if (entry.TEAM == "ENEMY") result = "push_enemy";
			}
			else if (entry.KIND == "EVENT") {
				result = "push_event";
			}
			else {
				show_debug_message("WTF!!!");
			}

	        // 次で使うようにctxに保持（モック）
	        ctx.next_entry = entry;
		}
    };
}