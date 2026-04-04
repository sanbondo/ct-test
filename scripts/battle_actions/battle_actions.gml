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


function ActionEnemyMove(_actorId) : ActionBase("ActionEnemyMove") constructor {
    actorId = _actorId;

    /// @type { Struct.EnemyRuntime }
    actor = global.BattleRuntime.units.get(actorId);
    board = global.BattleRuntime.board;

    MOVE_STATE_INIT = "INIT";
    MOVE_STATE_PREVIEW = "PREVIEW";
    MOVE_STATE_WAITING = "WAITING";
    MOVE_STATE_DONE = "DONE";

    state = MOVE_STATE_INIT;
    wait_time = 0;
    wait_before_move = 20;
    wait_after_move = 20;

    _enter = function(ctrl, ctx, phase) {
        _super_enter(ctrl, ctx, phase);

        actor.find_target();
        targetCell = actor.make_move_decision();
        if (targetCell.gridX != actor.gridX || targetCell.gridY != actor.gridY) {
            // 移動先が現在地と異なる場合のみ移動アクションを積む
            state = MOVE_STATE_PREVIEW;
            LOG(string("ActionEnemyMove: Actor {0} will move to ({1}, {2})", actorId, targetCell.gridX, targetCell.gridY));
        } else {

            // そうでない場合はこのアクションは即終了
            board.analysis.moveMap.reset();
            is_done = true;
            result = "done";
            actor.isActed = true; 
        }
    };

    update = function(ctrl, ctx, phase) {
        switch (state) {
            case MOVE_STATE_PREVIEW:
                // wait for a few frames to show the move preview (e.g. highlight the target cell)
                wait_time += 1;
                if (wait_time >= wait_before_move) { 
                    var goalX = targetCell.gridX;
					var goalY = targetCell.gridY;
					movePath = board.analysis.moveMap.build_path(goalX, goalY);
					gp_di = movePath[0][0];
					gp_dj = movePath[0][1];
                    state = MOVE_STATE_WAITING;

                    wait_time = 0; // reset wait time for the next state
                }
                break;

            case MOVE_STATE_WAITING:
                if (array_length(movePath) > 0) {
					if (oIso.move_unit(actor.artId, gp_di, gp_dj, 5)) {
						array_delete(movePath, 0, 1);
			
						if (array_length(movePath) > 0) {
							gp_di = movePath[0][0];
							gp_dj = movePath[0][1];
						}
					}
				}
				else {
					state = MOVE_STATE_DONE;
					board.remove_unit(actor.instanceId);
					board.place_unit(actor.instanceId, actor.artId.grid_x, actor.artId.grid_y);
					actor.gridX = actor.artId.grid_x;
					actor.gridY = actor.artId.grid_y;

                    board.analysis.moveMap.reset();
				}
				break;

            case MOVE_STATE_DONE:
                wait_time += 1;
                if (wait_time >= wait_after_move) {
                    is_done = true;
                    result = "done";

                    actor.isMoved = true; // UnitRuntimeの移動済みフラグも立てる（UIの表示に使う）
                }
                break;
        }
    };
    _exit = _super_exit;
};


function ActionEnemyAbility(_actor_id) : ActionBase("ActionEnemyAbility") constructor {
    actor_id = _actor_id;

    /// @type { Struct.EnemyRuntime }
    actor = global.BattleRuntime.units.get(actor_id);
    board = global.BattleRuntime.board;

    /// @type { Struct.AbilityMasterDB }
    abilityDB = global.AbilityMasterDB;

    STATE_INIT = "INIT";
    STATE_PREVIEW = "PREVIEW";
    STATE_WAIT_ABILITY = "WAIT_ABILITY";
    STATE_DONE = "DONE";

    state = STATE_INIT;
    wait_time = 0;
    wait_before_ability = 20;
    wait_after_ability = 20;

    selection = {
        abilityId: undefined,
        ability: undefined,
        targetUnit: undefined,
        targetCell: undefined,
        targetInstanceIds: [],
    }

    /// @type { Struct.AnimePlayer | undefined }
    animePlayer = undefined;

    _clear_selection = function() {
        selection.abilityId = undefined;
        selection.ability = undefined;
        selection.targetUnit = undefined;
        selection.targetCell = undefined;
        selection.targetInstanceIds = [];
    }

    _enter = function(ctrl, ctx, phase) {
        _super_enter(ctrl, ctx, phase);
    };

    _exit = function(ctrl, ctx, phase) {
        _super_exit(ctrl, ctx, phase);
        board.analysis.targetMap.reset();
    };

    update = function(ctrl, ctx, phase) {
        switch (state) {
            case STATE_INIT:
                // AI selects ability (for now, use first ability)
                selection.abilityId = actor.currentStats.abilities[0];

                /// @type { Struct.Ability }
                selection.ability = abilityDB.get(selection.abilityId);

                // AI selects target (for now, find first valid target)
                actor.find_target();
                var targetUnitId = actor.targetInstanceId; // 事前にEnemyRuntimeのfind_targetで決めておく想定

                if (targetUnitId == noone) {
                    // No valid target found, action done
                    is_done = true;
                    result = "done";
                    actor.isActed = true;
                    return;
                }

                /// @type { Struct.UnitRuntimeBase }
                selection.targetUnit = global.BattleRuntime.units.get(targetUnitId);
                selection.targetCell = {
                    gridX: selection.targetUnit.gridX,
                    gridY: selection.targetUnit.gridY
                };
                selection.targetInstanceIds = [selection.targetUnit.instanceId];

                // Show preview
                board.analysis.targetMap.reset();
                board.analysis.targetMap.data[selection.targetCell.gridX][selection.targetCell.gridY].active = true;

                state = STATE_PREVIEW;
                LOG(string("ActionEnemyAbility: Actor {0} will use ability {1} on unit at ({2}, {3})", 
                    actor_id, selection.abilityId, selection.targetCell.gridX, selection.targetCell.gridY));
                break;

            case STATE_PREVIEW:
                wait_time += 1;
                if (wait_time >= wait_before_ability) {
                    // Start animation
                    var animationId = selection.ability.animationId;
                    var animation = global.AnimationMasterDB.get(animationId);
                    animePlayer = new AnimePlayer(
                        animation,
                        actor.gridX,
                        actor.gridY,
                        selection.targetCell.gridX,
                        selection.targetCell.gridY
                    );

                    board.analysis.targetMap.reset();
                    state = STATE_WAIT_ABILITY;
                    wait_time = 0; // reset for next state
                }
                break;

            case STATE_WAIT_ABILITY:
                animePlayer.update();
                if (animePlayer.is_done) {
                    state = STATE_DONE;
                }
                break;

            case STATE_DONE:
                wait_time += 1;
                if (wait_time >= wait_after_ability) {
                    is_done = true;
                    result = "done";
                    actor.isActed = true;
                }
                break;
        }
    }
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


