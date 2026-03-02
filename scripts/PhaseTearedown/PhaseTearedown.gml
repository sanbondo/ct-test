// ---------------------------
// TEARDOWN
// ---------------------------
function PhaseTeardown() : PhaseBase("TEARDOWN") constructor {
    can_accept_input = true;

    _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);

        base_layers = [
            new LayerDebugText("t1", "TEARDOWN reason=" + string(ctx.end_reason), 20, 20),
            new LayerDebugText("t2", "Press SPACE to exit.", 20, 40),
        ];
    };

    update = function(ctrl, ctx) {
        // 何かしらリザルト表示したいならoverlayで
        if (stack_len(overlays) == 0) {
            push_overlay(ctrl, ctx, new OverlaySlideDialog("Result", "Battle finished: " + string(ctx.end_reason)));
        }

        // overlay/actionの標準ルール
        _super_update(ctrl, ctx);

        // SPACEで終了
        if (keyboard_check_pressed(vk_space)) {
            is_done = true;
            result = "to_exit";
        }
    };
}