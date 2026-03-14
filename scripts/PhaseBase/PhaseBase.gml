// ---------------------------
// Phase (モード：Player/Enemy/Event...)
// ---------------------------
function PhaseBase(_name) constructor {
    name = _name;
    is_done = false;
    result = "";

    // Phaseごとのスタック/レイヤ
    actions  = StackCreate();
    overlays = StackCreate();
    base_layers = []; // 下から順に描く
	ui = new UIRouterCreate(self);

    can_accept_input = true;
    input_consumed = false;

    _super_enter = function(ctrl, ctx) { LOG("PHASE ENTER: " + name); };
    _exit  = function(ctrl, ctx) { LOG("PHASE EXIT : " + name); };

    // 描画は「base -> overlays」の合成
    draw = function(ctrl, ctx) {
        // base layers
        for (var i = 0; i < array_length(base_layers); i++) {
            var lay = base_layers[i];
            if (!is_undefined(lay) && is_method(lay.draw)) lay.draw(ctrl, ctx);
        }

        // UI描画は router に任せる
		ui.draw(ctrl, ctx);
    };

    // 入力先：overlayがあればそのトップ、無ければPhase
    get_input_target = function() {
        var ov = stack_peek(overlays);
        if (!is_undefined(ov) && ov.blocks_input) return ov;
        return self;
    };

    // Phaseが入力を受ける場合
    on_input = function(ctrl, ctx) {
        // 何もしない
    };

    // 進行ルール（重要）
    _super_update = function(ctrl, ctx) {
        input_consumed = false;

		// 1) UI更新（キャンセル挙動もここに集約できる）
	    ui._update(ctrl, ctx, self);

	    // 2) base layer update（必要なら）
	    for (var i = 0; i < array_length(base_layers); i++) {
            var lay = base_layers[i];
            if (!is_undefined(lay)) {
				if (!is_undefined(lay.update) && is_method(lay.update)) lay.update(ctrl, ctx);
				else if (!is_undefined(lay._super_update) && is_method(lay._super_update)) {
					lay._super_update(ctrl, ctx);
				}
			}
        }

        // 3) actionがあればトップを更新
        var act = stack_peek(actions);
        if (!is_undefined(act)) {
            act.update(ctrl, ctx, self);

            if (act.is_done) {
                act._exit(ctrl, ctx, self);
                stack_pop(actions);
            }
            return;
        }

        // 4) actionが空なら phase完了（デフォルト）
        is_done = true;
        result = "resume";
    };

    // helpers
    push_action = function(ctrl, ctx, act) {
        stack_push(actions, act);
        act._enter(ctrl, ctx, self);
    };

    push_overlay = function(ctrl, ctx, ov) {
        stack_push(overlays, ov);
        ov._enter(ctrl, ctx);
    };
}