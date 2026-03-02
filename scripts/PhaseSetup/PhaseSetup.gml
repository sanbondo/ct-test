// ---------------------------
// SETUP
// ---------------------------
function PhaseSetup() : PhaseBase("SETUP") constructor {
	_enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        base_layers = [
            new LayerDebugText("setup_text", "SETUP (mock loading) ...", 20, 20)
        ];

        // モックロード
        push_action(ctrl, ctx, new ActionWait(20));
		
		instance_create_depth(0, 0, 0, _ObjCT);
		instance_create_depth(0, 0, 0, obj_turn_ui_controller);

        // 例：入場時イベントをoverlayで出す（任意）
        //push_overlay(ctrl, ctx, new OverlaySlideDialog("Stage Start", "This is a mock setup overlay."));
		//push_overlay(ctrl, ctx, new OverlayGlobalMenu());
		//
		//push_overlay(ctrl, ctx, new OverlayUnitMenu(500, 500, ["Attack", "Skill", "Wait"]));
		
		// Mock wait
		//push_action(ctrl, ctx, new ActionShowOverlaySlideDialog("Stage Start", "This is a mock setup overlay. Press to continue..."));
    };

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (is_done) {
            result = "to_run";
        }
    };
}