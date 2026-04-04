// ---------------------------
// ENEMY TURN
// ---------------------------
function PhaseEnemyTurn(_actor_id) : PhaseBase("ENEMY_TURN") constructor {
    actor_id = _actor_id;
	focus_actor_id = actor_id;
	
    can_accept_input = false;

    _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);

        base_layers = [
            new LayerDebugText("e1", "ENEMY TURN actor=" + string(actor_id), 20, 20),
            new LayerDebugText("e2", "(mock AI thinking...)", 20, 40),
			new LayerStatusWindow(),
        ];

        // push_action(ctrl, ctx, new ActionWait(40));
        push_action(ctrl, ctx, new ActionEnemyAbility(actor_id));
        push_action(ctrl, ctx, new ActionEnemyMove(actor_id));
    };

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (is_done) {
            ctx.turn_count += 1;
            result = "resume";
        }
    };
}