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
		show_debug_message("-- Next entry: {0}", entry);

		if (entry.entryType == ENTRY_TYPE_UNIT) {
			var unit = entry.payload.actor;
			
			if (unit.team == "PLAYER") {
				next_result = "push_player";
				
				oCursor.gp_di = unit.gridX;
				oCursor.gp_dj = unit.gridY;
				oCursor.gp_step = 110;
				iso_camera_pan_to_grid(oIso._camera, unit.gridX, unit.gridY, 0, 1/6, "in_out_cubic");
				show_debug_message("-- PAN: ({0}, {1})", unit.gridX, unit.gridY);

				// update targets
				var enemies = global.BattleRuntime.units.get_by_team("ENEMY", true);
				for (var i=0; i<array_length(enemies); i++) {
					/// @type { Struct.EnemyRuntime }
					var enemy = enemies[i];
					enemy.find_target();
				}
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
			global.BattleRuntime.board.analysis.threatMap.build(unit.instanceId);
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


#macro TOKEN_MODE_INTERRUPT "INTERRUPT"
#macro TOKEN_MODE_CHANGE_TURN "CHANGE_TURN"
#macro TOKEN_MODE_STAY "STAY_SAME"

function TurnToken(params={}) : StructBase() constructor {
	mode = TOKEN_MODE_STAY;
	team = TEAM_PLAYER; // TEAM_PLAYER or TEAM_ENEMY
	reason = ""; // for interrupt
	entry = undefined; // for interrupt

	parse_args(params);
}


function InterruptToken(params={}) : StructBase() constructor {
	instanceId = noone;
	remaining = 0;
	team = TEAM_PLAYER;

	parse_args(params);
}


function HybridTurnManager() : StructBase() constructor {
	/// @type { Array<Struct.InterruptToken> }
	queue = [];

    poll_interrupt = function(ctx) {
        if (array_length(queue) <= 0) return undefined;
        return array_shift(queue);
    };

	/// @param { Array<Struct.InterruptToken> } token
    request_interrupt = function(token) {
        array_push(queue, token);
    };

	find_first = function(team) {
		/// @type { Struct.UnitRuntimeCache }
		var units = global.BattleRuntime.units;
		var instanceIds = units.get_keys();
		for (var i=0; i<array_length(instanceIds); i++) {
			/// @type { Struct.UnitRuntimeBase }
			var unit = units.get(instanceIds[i]);
			if (unit.team == team && unit.isActed == false) return unit;
		}
		return undefined;
	}

	resolve_next_token = function(ctx) {
		/// @type { Struct.UnitRuntimeCache }
		var units = global.BattleRuntime.units;

		if (array_length(queue) <= 0) {
			// 割り込みトークンがない場合、通常のターン進行を続ける
			if (ctx.current_turn == TEAM_PLAYER) {
				var unit = find_first(TEAM_PLAYER);
				if (unit != undefined) {
					// 行動可能なユニットが見つかったら、そのユニットのターンを開始するトークンを返す
					var entry = new EntryRuntime(
						"",
						ENTRY_TYPE_UNIT,
						{ "instanceId": unit.instanceId, "actor": unit }
					);

					return new TurnToken({ 
						mode: TOKEN_MODE_STAY, 
						team: TEAM_PLAYER, 
						reason: "Next player unit turn", 
						entry: entry,
					});
				}

				// 全てのユニットが行動済みの場合、敵ターンに移行するトークンを返す
				var nextUnit = find_first(TEAM_ENEMY);
				if (nextUnit != undefined) {
					// 次の敵ユニットがいる場合は、そのユニットのターンを開始するトークンを返す
					var entry = new EntryRuntime(
						"",
						ENTRY_TYPE_UNIT,
						{ "instanceId": nextUnit.instanceId, "actor": nextUnit }
					);

					return new TurnToken({ 
						mode: TOKEN_MODE_CHANGE_TURN, 
						team: TEAM_ENEMY, 
						reason: "All player units acted, switch to enemy turn", 
						entry: entry,
					});
				}
				show_debug_message("All player units have acted, but no enemy units found!"); // これはおかしいはず
			}
			else if (ctx.current_turn == TEAM_ENEMY) {
				var unit = find_first(TEAM_ENEMY);
				if (unit != undefined) {
					// 行動可能なユニットが見つかったら、そのユニットのターンを開始するトークンを返す
					var entry = new EntryRuntime(
						"",
						ENTRY_TYPE_UNIT,
						{ "instanceId": unit.instanceId, "actor": unit }
					);

					return new TurnToken({ 
						mode: TOKEN_MODE_STAY, 
						team: TEAM_ENEMY, 
						reason: "Next enemy unit turn", 
						entry: entry,
					});
				}

				// 全てのユニットが行動済みの場合、敵ターンに移行するトークンを返す
				var nextUnit = find_first(TEAM_PLAYER);
				if (nextUnit != undefined) {
					// 次の敵ユニットがいる場合は、そのユニットのターンを開始するトークンを返す
					var entry = new EntryRuntime(
						"",
						ENTRY_TYPE_UNIT,
						{ "instanceId": nextUnit.instanceId, "actor": nextUnit }
					);

					return new TurnToken({ 
						mode: TOKEN_MODE_CHANGE_TURN, 
						team: TEAM_PLAYER, 
						reason: "All enemy units acted, switch to player turn", 
						entry: entry,
					});
				}
				show_debug_message("All enemy units have acted, but no player units found!"); // これはおかしいはず
			}
			else {
				show_debug_message("Invalid current turn team: {0}", ctx.current_turn);
				return undefined;
			}

			return undefined;
		}

		/// @type { Struct.InterruptToken }
		var token = array_shift(queue);
		var entry = new EntryRuntime(
			"",
			ENTRY_TYPE_UNIT,
			{ "instanceId": token.instanceId, "actor": units.get(token.instanceId) }
		);

		return new TurnToken({ 
			mode: TOKEN_MODE_INTERRUPT, 
			team: token.team, 
			reason: "interrupt",
			entry: entry,
		});
	};

	get_next_entry = function(ctx) {
		var units = global.BattleRuntime.units;
		var token = resolve_next_token(ctx);
		if (token == undefined) {
			show_debug_message("No more turns available!");
			return undefined;
		}
		else if (token.mode == TOKEN_MODE_INTERRUPT) {
			// 割り込みトークンの場合、そのままエントリーを返す
			return token.entry;
		}
		else if (token.mode == TOKEN_MODE_STAY) {
			// 継続トークンの場合、そのままエントリーを返す
			return token.entry;
		}
		else if (token.mode == TOKEN_MODE_CHANGE_TURN) {
			// ターン交代の場合、ユニットの行動状態をリセット
			/// @type { Array<Struct.UnitRuntimeBase> }
			var instances = units.get_by_team(ctx.current_turn, true);
			
			for (var i=0; i<array_length(instances); i++) {
				var unit = instances[i];
				unit.reset();
			}
			ctx.current_turn = token.team; // ターンを切り替える
			return token.entry;
		}
	};
}