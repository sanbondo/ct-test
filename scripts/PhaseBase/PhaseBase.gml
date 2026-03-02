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

    can_accept_input = true;

    _super_enter = function(ctrl, ctx) { LOG("PHASE ENTER: " + name); };
    _exit  = function(ctrl, ctx) { LOG("PHASE EXIT : " + name); };

    // 描画は「base -> overlays」の合成
    draw = function(ctrl, ctx) {
        // base layers
        for (var i = 0; i < array_length(base_layers); i++) {
            var lay = base_layers[i];
            if (!is_undefined(lay) && is_method(lay.draw)) lay.draw(ctrl, ctx);
        }

        // overlays (下から上)
        for (var j = 0; j < stack_len(overlays); j++) {
            var ov = overlays.items[j];
            if (!is_undefined(ov) && is_method(ov.draw) && ov.is_visible) ov.draw(ctrl, ctx);
        }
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
        // 1) overlayがあれば、トップからactiveなものを探して更新
	    for (var k = stack_len(overlays) - 1; k >= 0; k--) {
	        var ov = overlays.items[k];
	        if (!is_undefined(ov) && ov.is_visible && ov.is_active) {
	            ov.update(ctrl, ctx);

	            // 終了ならpop（※この挙動は今まで通り）
	            if (ov.is_done) {
	                ov._exit(ctrl, ctx);
	                array_delete(overlays.items, k, 1);
	            }
	            return; // overlayが更新されたらここで終わり
	        }
	    }

        // 2) base layerのupdate（必要なら）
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
		
		// Don't be done if inactive or invisible overlays exist
		for (var k = stack_len(overlays) - 1; k >= 0; k--) {
	        var ov = overlays.items[k];
	        if (!is_undefined(ov) && (!ov.is_visible || !ov.is_active)) {
				return;
			}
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