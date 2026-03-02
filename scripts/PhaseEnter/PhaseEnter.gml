// ---------------------------
// ENTER
// ---------------------------
function PhaseEnter() : PhaseBase("ENTER") constructor {
	_enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        base_layers = [
            new LayerDebugText("enter_text", "ENTER (boot) ...", 20, 20)
        ];

        // ちょっと待ってsetupへ
        push_action(ctrl, ctx, new ActionWait(20));
    };

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (is_done) {
            result = "to_setup";
        }
    };
}