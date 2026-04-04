function ActionAbilityRoot(_actor_id) : ActionBase("ActionAbilityRoot") constructor {
    actor_id = _actor_id;

    /// @type { Struct.PlayerRuntime | Struct.EnemyRuntime }
	actor = global.BattleRuntime.units.get(actor_id);
	board = global.BattleRuntime.board;

    /// @type { Struct.AbilityMasterDB }
    abilityDB = global.AbilityMasterDB;

    STATE_INIT = "INIT";
    STATE_SELECT_ABILITY = "SELECT_ABILITY";
    STATE_PREVIEW_TARGET = "PREVIEW_TARGET";
    STATE_SELECT_TARGET = "SELECT_TARGET";
    STATE_PREVIEW_IMPACT = "PREVIEW_IMPACT";
    STATE_SELECT_IMPACT = "SELECT_IMPACT";
    STATE_WAIT_ABILITY = "WAIT_ABILITY";
    STATE_DONE = "DONE";

    ROUTE_SELECT_ABILITY = "SELECT_ABILITY";

    state = STATE_INIT;

    selection = {
        abilityId: undefined,
        ability: undefined,
        targetCell: undefined,
        targetDirection: undefined,
        targetInstanceIds: [],
    }
	
    /// @type { Struct.AnimePlayer | undefined }
	animePlayer = undefined;

    _clear_selection = function() {
        selection.abilityId = undefined;
        selection.ability = undefined;
        selection.targetCell = undefined;
        selection.targetDirection = undefined;
        selection.targetInstanceIds = [];
    }

    _enter = function(ctrl, ctx, phase) {
        _super_enter(ctrl, ctx, phase);
    }
	
	_exit = _super_exit;

    update = function(ctrl, ctx, phase) {
        switch (state) {
            case STATE_INIT:
                phase.ui.push_route(
                    ctrl, ctx,
                    ROUTE_SELECT_ABILITY,
                    new OverlayAbilityList(actor_id),
                    { underlay: "suspend", cancel: "delegate", auto_pop_on_result: false }
                );
                
                state = STATE_SELECT_ABILITY;
                /* 
                selection.abilityId = actor.currentStats.abilities[0]; // TODO: temp auto-select first ability
				selection.ability = abilityDB.get(selection.abilityId);
                state = STATE_PREVIEW_TARGET;
                */
                break;

            case STATE_SELECT_ABILITY:
                var r = phase.ui.find_route(ROUTE_SELECT_ABILITY);
                if (is_undefined(r) || !r.done) return;

                if (r.result_kind == "cancel") {
                    // back to unit menu
                    //phase.ui.pop_route(ctrl, ctx);
                    state = STATE_DONE;
                    return;
                }
                else if (r.result_kind == "ability") {
                    selection.abilityId = r.result_value;

                    /// @type { Struct.Ability }
                    selection.ability = abilityDB.get(selection.abilityId);
                    state = STATE_PREVIEW_TARGET;

                    r.done = false; // reset for future use
                }
                break;

            case STATE_PREVIEW_TARGET:
                /// @type { Struct.AbilityTargeting }
                var targeting = selection.ability.targeting;

                switch (targeting.targetMode) {
                    case TARGETING_MODE_UNIT:
                    case TARGETING_MODE_CELL:
                        // Handle unit targeting logic
                        var shape = targeting.rangeShape;
                        var cells = [];
                        switch (shape) {
                            case RANGE_SHAPE_DIAMOND:
                                cells = board.analysis.get_cells_in_diamond(actor.gridX, actor.gridY, actor.gridH, targeting.rangeMin, targeting.rangeMax, 1);
                                break;
                        }

                        // Highlight these cells on the board, etc.
                        board.analysis.targetMap.reset();
                        for (var i = 0; i < array_length(cells); i++) {
                            var cell = cells[i];

                            /// @type { Struct.GridMap }
                            var targetMap = board.analysis.targetMap;
                            targetMap.data[cell.gridX][cell.gridY].active = true;
                        }
                        state = STATE_SELECT_TARGET;
                        oCursor.status = e__Cursor_Status.Active;
                        oCursor.jump_to(actor.gridX, actor.gridY);

                        phase.ui.push_route(
                            ctrl, ctx,
                            "BOARD_SELECT",
                            new OverlayBoardSelectAdaptor({
                                selectMode: "cell",
                            }),
                            {underlay: "hide", cancel: "delegate", auto_pop_on_result: false}
                        );
                        break;

                    // Add more cases as needed
                }
                break;

            case STATE_SELECT_TARGET:
                var route = phase.ui.find_route("BOARD_SELECT");
				if (!route.done) return;
				
				if (route.result_kind == "cancel") {
					oCursor.jump_to(actor.gridX, actor.gridY);
                    oCursor.status = e__Cursor_Status.Inactive;
                    board.analysis.targetMap.reset();
                    state = STATE_SELECT_ABILITY;
                    phase.ui.pop_route(ctrl, ctx); // close board select
					return;
				}
				else if (route.result_kind == "ok") {
					var goalX = oCursor.grid_x;
					var goalY = oCursor.grid_y;
                    var goalH = board.get_cell_height(goalX, goalY);

                    if (board.analysis.targetMap.data[goalX][goalY].active) {
                        // Valid target selected
                        show_debug_message("Selected target cell (within the range): ({0}, {1})", goalX, goalY);
                    }
                    else {
                        // Invalid target, ignore
                        show_debug_message("Invalid target cell (outside the range): ({0}, {1})", goalX, goalY);
                        route.done = false; // reset for future use
                        return;
                    }
                    
                    /// @type { Struct.AbilityTargeting }
                    var targeting = selection.ability.targeting;
                    if (targeting.requireOccupied) {
                        /// @type { Struct.PlayerRuntime | Struct.EnemyRuntime }
                        var unitId = board.get_unit_at(goalX, goalY);
                        if (unitId == noone) {
                            // Must select an occupied cell
                            show_debug_message("Must select an occupied cell");
							route.done = false;
                            return;
                        }
                        
                        /// @type { Struct.UnitRuntimeBase }
						var unit = global.BattleRuntime.units.get(unitId);
                        if (!targeting.allowFriend && unit.team == actor.team) {
                            // Can't target friendlies
                            show_debug_message("Can't target friendlies");
							route.done = false;
                            return;
                        }
                        selection.targetInstanceIds = [unit.instanceId];
                    }

                    show_debug_message("Final selected target cell: ({0}, {1})", goalX, goalY);
					selection.targetCell = { gridX: goalX, gridY: goalY };

                    show_debug_message("Target mode: {0}", targeting.targetMode);
                    if (targeting.targetMode == TARGETING_MODE_UNIT) {
                        var animationId = selection.ability.animationId;
						var animation = global.AnimationMasterDB.get(animationId);
						animePlayer = new AnimePlayer(animation, actor.gridX, actor.gridY, selection.targetCell.gridX, selection.targetCell.gridY);

                        board.analysis.targetMap.reset();
                        oCursor.status = e__Cursor_Status.Inactive;
                        route.done = true;

                        state = STATE_WAIT_ABILITY;
                    }
                    else if (targeting.targetMode == TARGETING_MODE_CELL) {
                        var impact = selection.ability.impact;
                        var shape = impact.rangeShape;
                        var cells = [];
                        switch (shape) {
                            case RANGE_SHAPE_DIAMOND:
                                cells = board.analysis.get_cells_in_diamond(
                                    goalX, goalY, goalH, impact.rangeMin, impact.rangeMax, 1000
                                );
                                break;
                        }

                        /// @type { Struct.GridMap }
                        var targetMap = board.analysis.targetMap;
                        targetMap.reset();
                        for (var i = 0; i < array_length(cells); i++) {
                            var cell = cells[i];
                            targetMap.data[cell.gridX][cell.gridY].active = true;
                        }
                        state = STATE_PREVIEW_IMPACT;
                        oCursor.status = e__Cursor_Status.Inactive;

                        route.done = false; // reset for future use
                    }
                    else {
                        state = STATE_PREVIEW_IMPACT;
                    }
				}
                break;

            case STATE_PREVIEW_IMPACT:
                var route = phase.ui.find_route("BOARD_SELECT");
				if (!route.done) return;
				
				if (route.result_kind == "cancel") {
                    route.done = false;
                    board.analysis.targetMap.reset();
                    state = STATE_PREVIEW_TARGET;
                    return;
                }
                break;

            case STATE_SELECT_IMPACT:
                break;

            case STATE_WAIT_ABILITY:
				animePlayer.update();
				if (animePlayer.is_done) {
					state = STATE_DONE;
				}
                break;

            case STATE_DONE:
                is_done = true;
				phase.req_end_turn = true; // Phaseへ手番終了通知
                actor.isActed = true;
				// phase.ui.pop_route(ctrl, ctx);
                break;
        }
    }
}