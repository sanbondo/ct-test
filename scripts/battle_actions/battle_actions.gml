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
            is_done = true;
            result = "done";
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
                }
                break;
        }
    };

    _exit = _super_exit;
};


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


