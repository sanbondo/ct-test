/// scr_ui_router.gml
/// UI Router: overlay stack + route stack
///
/// underlay: "keep" | "suspend" | "hide" | "close"
/// cancel:   "pop_route" | "delegate" | "none"
/// auto_pop_on_result: true/false

function UIRouterCreate(_phase) constructor {
    phase = _phase;
    overlays = [];   // [{ov, owner_tag?}, ...] 参照保持
    routes = [];     // [{name, ov, opts, snapshot}, ...]

    // ---- overlay helpers ----
    _find_overlay_index = function(ov) {
        for (var i = array_length(self.overlays) - 1; i >= 0; i--) {
            if (self.overlays[i].ov == ov) return i;
        }
        return -1;
    };
	
	has_route = function(name) {
	    for (var i = array_length(self.routes) - 1; i >= 0; i--) {
	        if (self.routes[i].name == name) return true;
	    }
	    return false;
	};
	
	find_route = function(name) {
	    for (var i = array_length(self.routes) - 1; i >= 0; i--) {
	        if (self.routes[i].name == name) return self.routes[i];
	    }
	    return undefined;
	};

    present = function(ctrl, ctx, ov, owner_tag) {
        // 既に存在するなら二重追加しない
        if (self._find_overlay_index(ov) >= 0) return;
        array_push(self.overlays, { ov: ov, owner_tag: owner_tag });
        ov._enter(ctrl, ctx);
    };

    dismiss = function(ctrl, ctx, ov) {
        var idx = self._find_overlay_index(ov);
        if (idx < 0) return false;
        self.overlays[idx].ov._exit(ctrl, ctx);
        array_delete(self.overlays, idx, 1);
        return true;
    };

    set_state = function(ov, active, visible) {
        if (!is_undefined(active))  ov.is_active  = active;
        if (!is_undefined(visible)) ov.is_visible = visible;
    };

    // ---- routing ----
    push_route = function(ctrl, ctx, name, ov, opts, owner_tag) {
        // opts defaults
        if (is_undefined(opts)) opts = {};
        if (!variable_struct_exists(opts, "underlay")) opts.underlay = "keep";
        if (!variable_struct_exists(opts, "cancel")) opts.cancel = "pop_route";
        if (!variable_struct_exists(opts, "auto_pop_on_result")) opts.auto_pop_on_result = false;

        // snapshot: 既存overlayの状態を保存して、復帰時に戻す
        var snap = [];
        for (var i = 0; i < array_length(self.overlays); i++) {
            var u = self.overlays[i].ov;
            array_push(snap, { ov: u, a: u.is_active, v: u.is_visible });
        }

        // underlay policy を適用（既存overlayに対して）
        switch (opts.underlay) {
            case "keep":
                // 何もしない
                break;
				
            case "suspend":
                for (var i = 0; i < array_length(self.overlays); i++) {
                    self.overlays[i].ov.is_active = false;
                    // visibleは維持
                }
                break;
				
            case "hide":
                for (var i = 0; i < array_length(self.overlays); i++) {
					var overlay = self.overlays[i].ov;
                    self.overlays[i].ov.is_active = false;
                    self.overlays[i].ov.is_visible = false;
                }
                break;
				
            case "close":
                // 全部閉じる（必要なら特定タグのみ閉じるに拡張可）
                for (var i = array_length(self.overlays) - 1; i >= 0; i--) {
                    var x1 = self.overlays[i].ov;
                    x1._super_exit(ctrl, ctx);
                    array_delete(self.overlays, i, 1);
                }
                break;
        }

        // 新overlayを前面に出す
        self.present(ctrl, ctx, ov, owner_tag);

        // routeを積む
        array_push(self.routes, {
            name: name,
            ov: ov,
            opts: opts,
            snapshot: snap,
            // 結果
            done: false,
            result_kind: "",
            result_value: undefined
        });
    };

    pop_route = function(ctrl, ctx) {
        var n = array_length(self.routes);
        if (n <= 0) return undefined;

        var r = self.routes[n - 1];
        // ルートoverlayを閉じる
        self.dismiss(ctrl, ctx, r.ov);
		
		// snapshotで下地を復帰
        for (var i = 0; i < array_length(r.snapshot); i++) {
            var s = r.snapshot[i];
            // 既に閉じられている場合もあるので存在チェック
            if (self._find_overlay_index(s.ov) >= 0) {
                s.ov.is_active  = s.a;
                s.ov.is_visible = s.v;
            }
        }

        array_pop(self.routes);
        return r;
    };

    peek_route = function() {
        var n = array_length(self.routes);
        if (n <= 0) return undefined;
        return self.routes[n - 1];
    };

    // ---- update/draw/input ----
    get_top_active_overlay = function() {
        for (var i = array_length(self.overlays) - 1; i >= 0; i--) {
            var ov = self.overlays[i].ov;
            if (ov.is_visible && ov.is_active) return ov;
        }
        return undefined;
    };

    _update = function(ctrl, ctx, phase) {
        var r = self.peek_route();

        // キャンセル処理（Routeのcancel設定で変える）
        if (!is_undefined(r)) {
            if (r.opts.cancel == "pop_route") {
				show_debug_message("POPPING ...");
                // overlay側に cancel を渡す前に戻す（好みで逆でもOK）
                self.pop_route(ctrl, ctx);
                return;
            }
            // delegate/none は何もしない（overlayやactionに任せる）
        }

        // top overlayのみ update（modal前提）
        var ov = self.get_top_active_overlay();
        if (!is_undefined(ov) && !phase.input_consumed) {
            ov.update(ctrl, ctx);

            // 結果が出たら route に反映
            if (!is_undefined(r) && r.ov == ov && ov.has_result) {
                r.done = true;
                r.result_kind = ov.result_kind;
                r.result_value = ov.result_value;

                if (r.opts.auto_pop_on_result) {
					show_debug_message("AUTO-POPPING...");
                    self.pop_route(ctrl, ctx);
                }
				
				ov.has_result = false;
				
            }
        }
    };

    draw = function(ctrl, ctx) {
        for (var i = 0; i < array_length(self.overlays); i++) {
            var ov = self.overlays[i].ov;
            if (ov.is_visible) ov.draw(ctrl, ctx);
        }
    }
}