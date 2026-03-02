// ---------------------------
// ENEMY TURN
// ---------------------------
function PhaseEnemyTurn(_actor_id) : PhaseBase("ENEMY_TURN") constructor {
    actor_id = _actor_id;
    can_accept_input = false;

    _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);

        base_layers = [
            new LayerDebugText("e1", "ENEMY TURN actor=" + string(actor_id), 20, 20),
            new LayerDebugText("e2", "(mock AI thinking...)", 20, 40),
        ];

        // モック：敵思考＆行動（待つだけ）
        push_action(ctrl, ctx, new ActionWait(40));

        // 例：敵ターン開始時に演出overlay（任意）
        if (irandom(3) == 0) {
            push_overlay(ctrl, ctx, new OverlaySlideDialog("Enemy", "Enemy is acting..."));
        }
    };

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (is_done) {
            ctx.turn_count += 1;
            result = "resume";
        }
    };
}