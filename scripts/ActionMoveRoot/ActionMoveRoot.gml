function ActionMoveRoot(_actor_id) : ActionBase("ActionMoveRoot") constructor {
	actor_id = _actor_id;
	actor = global.BattleRuntime.units.get(actor_id);
	board = global.BattleRuntime.board;
	
	MOVE_STATE_INIT = "INIT";
	MOVE_STATE_COMPUTE_RANGE = "COMPUTE_RANGE";
	MOVE_STATE_SELECT_DEST = "SELECT_DEST";
	MOVE_STATE_EXEC_MOVE = "EXEC_MOVE";
	MOVE_STATE_WAIT_MOVE = "WAIT_MOVE";
	MOVE_STATE_DONE = "DONE";
	
	state = MOVE_STATE_INIT;
	origin = undefined;
	movePath = undefined;
	selectedCell = undefined;
	
	_enter = function(ctrl, ctx, phase) {
		_super_enter(ctrl, ctx, phase);
	
	}
	
	_exit = _super_exit;
	
	
	update = function(ctrl, ctx, phase) {
		switch (state) {
			case MOVE_STATE_INIT:
				state = MOVE_STATE_COMPUTE_RANGE;
				origin = { gridX: actor.gridX, gridY: actor.gridY };
				break;
				
			case MOVE_STATE_COMPUTE_RANGE:
				show_debug_message("Recomputing move range...");
				board.analysis.moveMap.compute(actor);
				show_debug_message("Recomputing threat...");
				// Compute threat map assuming the moving actor is removed from the board
				board.analysis.threatMap.compute(actor, actor_id);
				state = MOVE_STATE_SELECT_DEST;
				oCursor.jump_to(actor.gridX, actor.gridY);
				oCursor.status = e__Cursor_Status.Active;
				break;
				
			case MOVE_STATE_SELECT_DEST:
				if (!phase.ui.has_route("BOARD_SELECT")) {
	                phase.ui.push_route(
	                    ctrl, ctx,
	                    "BOARD_SELECT",
	                    new OverlayBoardSelectAdaptor({
	                        selectMode: "cell",
	                    }),
	                    {underlay: "hide", cancel: "delegate", auto_pop_on_result: false}
	                );

	                return;
	            }
				
				var route = phase.ui.find_route("BOARD_SELECT");
				if (!route.done) return;
				
				if (route.result_kind == "cancel") {
					oCursor.jump_to(origin.gridX, origin.gridY);
					
					state = MOVE_STATE_DONE;
					return;
				}
				else if (route.result_kind == "ok") {
					var goalX = oCursor.grid_x;
					var goalY = oCursor.grid_y;
					movePath = board.analysis.moveMap.build_path(goalX, goalY);
					gp_di = movePath[0][0];
					gp_dj = movePath[0][1];
				}
				
				selectedCell = route.result_value;
				state = MOVE_STATE_EXEC_MOVE;
				break;
				
			case MOVE_STATE_EXEC_MOVE:
				var route = phase.ui.find_route("BOARD_SELECT");
				if (route.result_kind == "cancel") {
					//state = MOVE_STATE_SELECT_DEST;
					//oIso.move_unit(actor.artId, origin.gridX, origin.gridY, 1000)
				}
				
				/// @type { Struct.PlayerRuntime }
				var unit = global.BattleRuntime.units.get(actor_id);
				if (array_length(movePath) > 0) {
					if (oIso.move_unit(unit.artId, gp_di, gp_dj, 5)) {
						array_delete(movePath, 0, 1);
			
						if (array_length(movePath) > 0) {
							gp_di = movePath[0][0];
							gp_dj = movePath[0][1];
						}
					}
				}
				else {
					state = MOVE_STATE_DONE;
					board.remove_unit(actor_id);
					board.place_unit(actor_id, unit.artId.grid_x, unit.artId.grid_y);
					unit.gridX = unit.artId.grid_x;
					unit.gridY = unit.artId.grid_y;
					unit.gridH = board.cells[unit.gridX][unit.gridY].gridH;
				}
				break;
				
			case MOVE_STATE_DONE:
				board.analysis.moveMap.reset();
				
				oCursor.status = e__Cursor_Status.Inactive;
				
				is_done = true;
				phase.ui.pop_route(ctrl, ctx);
				break;
		}
	}
}


function board_get_unit_pos(_actor_id) {
}