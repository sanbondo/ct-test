// ---------------------------
// EXIT
// ---------------------------
function PhaseExit() : PhaseBase("EXIT") constructor {
    can_accept_input = true;

    _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        base_layers = [
            new LayerDebugText("x1", "EXIT (mock). You can room_goto here.", 20, 20),
        ];
    };

    update = function(ctrl, ctx) {
        // ここでは何もしない（止まる）
		_super_update(ctrl, ctx);
    };
}