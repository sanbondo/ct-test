// ---------------------------
// RUN: 次行動者決定
// ---------------------------
function PhaseRun() : PhaseBase("RUN") constructor {
    can_accept_input = false;
	next_result = "";

   _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        base_layers = [
            new LayerDebugText("run_text", "RUN: selecting next actor ...", 20, 20)
        ];
		
		var entry = ctrl.turn_manager.get_next_entry(ctx);

		if (entry.entryType == ENTRY_TYPE_UNIT) {
			var unit = entry.payload.actor;
			
			if (unit.team == "PLAYER") {
				next_result = "push_player";
				
				oCursor.gp_di = unit.gridX;
				oCursor.gp_dj = unit.gridY;
				oCursor.gp_step = 110;
				iso_camera_pan_to_grid(oIso._camera, unit.gridX, unit.gridY, 0, 1/6, "in_out_cubic");
				show_debug_message("-- PAN: ({0}, {1})", unit.gridX, unit.gridY);
			}
			else if (unit.team == "ENEMY") {
				next_result = "push_enemy";
					
				oCursor.gp_di = unit.gridX;
				oCursor.gp_dj = unit.gridY;
				oCursor.gp_step = 110;
				iso_camera_pan_to_grid(oIso._camera,  unit.gridX, unit.gridY, 0, 1/6, "in_out_cubic");
				show_debug_message("-- PAN: ({0}, {1})", unit.gridX, unit.gridY);
			}
			
			// Update threatMap
			global.BattleRuntime.board.analysis.threatMap.build();
		}
		else if (entry.entryType == ENTRY_TYPE_EVENT) {
			next_result = "push_event";
		}
		else {
			show_debug_message("WTF!!!");
		}

	    // 次で使うようにctxに保持（モック）
	    ctx.next_entry = entry;
		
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
	        LOG("RUN -> next={0}", ctx.next_entry.entryType);
			result = next_result;
			
			/*
			if (ctx.next_entry.entryType == e__ENTRY_TYPE.UNIT) {
				var unit = entry.payload.actor;
				
				if (ctx.next_entry.TEAM == "ALLY") {
					result = "push_player";
				}
				else if (ctx.next_entry.TEAM == "ENEMY") {
					result = "push_enemy";
				}
			}
			else if (ctx.next_entry.KIND == "EVENT") {
				result = "push_event";
			}
			else {
				show_debug_message("WTF!!!");
			}
			*/
		}
    };
}