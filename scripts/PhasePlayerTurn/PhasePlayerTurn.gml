// ---------------------------
// PLAYER TURN
// ---------------------------
function PhasePlayerTurn(_actor_id) : PhaseBase("PLAYER_TURN") constructor {
    actor_id = _actor_id;
	
	mode = "UNIT_MENU";
	prev_mode = mode;
	
	req_open_attack_list = false;
	req_end_turn = false;
	
	// ---- helpers ----
	_clear_overlays = function(ctrl, ctx) {
        // overlaysを全部pop（exitも呼ぶ）
        while (stack_len(overlays) > 0) {
            var ov = stack_peek(overlays);
            ov._exit(ctrl, ctx);
            stack_pop(overlays);
        }
    };
	
	_get_overlay_named = function(_name) {
	    for (var i = 0; i < stack_len(overlays); i++) {
	        if (overlays.items[i].name == _name) return overlays.items[i];
	    }
	    return undefined;
	};
	
	_has_overlay_named = function(_name) {
        for (var i = 0; i < stack_len(overlays); i++) {
            if (overlays.items[i].name == _name) return true;
        }
        return false;
    };

    _close_overlay_named = function(ctrl, ctx, _name) {
        // 「その名前のoverlayがどこにあっても全部消す」簡易版
        // （本番は “特定1個だけ閉じる” でもOK）
        var kept = [];
        for (var i = 0; i < stack_len(overlays); i++) {
            var ov = overlays.items[i];
            if (ov.name == _name) {
                ov._exit(ctrl, ctx);
            } else {
                array_push(kept, ov);
            }
        }
        overlays.items = kept;
    };
	
	_switch_to_board_select = function(ctrl, ctx) {
        mode = "BOARD_SELECT";
        // 盤面選択中はユニットメニューは操作不可にしたい → 閉じる
        _close_overlay_named(ctrl, ctx, "OverlayUnitMenu");
        // 全体メニューは要件上 “不可” ではないので、開いててもOK（好みで閉じても良い）
    };
	
	_switch_to_unit_menu = function(ctrl, ctx) {
        mode = "UNIT_MENU";
        _ensure_unit_menu(ctrl, ctx);
    };
	
	_ensure_unit_menu = function(ctrl, ctx) {
        if (!_has_overlay_named("OverlayUnitMenu")) {
            push_overlay(ctrl, ctx, new OverlayUnitMenu(actor_id));
        }
    };

    _toggle_global_menu = function(ctrl, ctx) {
        if (_has_overlay_named("OverlayGlobalMenu")) {
            _close_overlay_named(ctrl, ctx, "OverlayGlobalMenu");
        } else {
            push_overlay(ctrl, ctx, new OverlayGlobalMenu());
        }
    };
	
	_enter_turn_order = function(ctrl, ctx) {
	    prev_mode = mode;
	    mode = "TURN_ORDER";

	    // 1) UnitMenuは残したまま inactive（選択状態保持）
	    var um = _get_overlay_named("OverlayUnitMenu");
	    if (!is_undefined(um)) {
	        um.is_active = false;
	        // 表示は残すなら true のまま。完全に隠すなら false。
	        um.is_visible = true;
	    }

	    // 2) GlobalMenuは「表示不可」なので、残すなら hidden+inactive
	    var gm = _get_overlay_named("OverlayGlobalMenu");
	    if (!is_undefined(gm)) {
	        gm.is_active = false;
	        gm.is_visible = false; // あるいは true にして薄く表示でもOK
	    }

	    // 3) 途中でAttackList等が開いてたら、これも同様に凍結/隠すのが安全
	    var al = _get_overlay_named("OverlayAttackList");
	    if (!is_undefined(al)) {
	        al.is_active = false;
	        al.is_visible = false;
	    }

	    // 4) TurnOrderはトップにpush（これだけactive）
	    // push_overlay(ctrl, ctx, new OverlayTurnOrder());
		obj_turn_ui_controller.status_mode = true;
	};
	
	_leave_turn_order = function(ctrl, ctx) {
	    mode = prev_mode;

	    // UnitMenu復帰
	    var um = _get_overlay_named("OverlayUnitMenu");
	    if (!is_undefined(um)) {
	        um.is_active = true;
	        um.is_visible = true;
	    } else {
	        // 万一無かったら作る（保険）
	        push_overlay(ctrl, ctx, new OverlayUnitMenu(actor_id));
	    }

	    // GlobalMenuは「戻ったあと表示していい」なら復帰（ただし自動で表示まではしない）
	    // ここは好み。以前開いてたなら復帰したい場合は visible=true に戻す。
	    var gm = _get_overlay_named("OverlayGlobalMenu");
	    if (!is_undefined(gm)) {
	        gm.is_active = true;
	        // 「以前開いてた状態を復帰」したいなら visible=true
	        // 「TURN_ORDERに入るとき強制的に閉じた扱い」にしたいなら visible=false のまま
	        // ここでは「閉じた扱い」にしておく：
	        gm.is_visible = false;
	    }

	    // AttackListも同様（ここでは閉じた扱い）
	    var al = _get_overlay_named("OverlayAttackList");
	    if (!is_undefined(al)) {
	        al.is_active = true;
	        al.is_visible = false;
	    }
	};

    _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);

        base_layers = [
            new LayerDebugText("p1", "PLAYER TURN actor=" + string(actor_id), 20, 20),
            new LayerDebugText("p2", "G:GlobalMenu  T:TurnOrder  B:Cancel (mode switch)", 20, 40),
            new LayerDebugText("p3", "Mode=" + mode, 20, 60),
        ];

        // モック：1手番の処理をactionで表現（ここでは待つだけ）
        //push_action(ctrl, ctx, new ActionWait(230));
		//push_action(ctrl, ctx, new ActionShowUnitMenu());
		
		push_overlay(ctrl, ctx, new OverlayUnitMenu(actor_id));
    };

    on_input = function(ctrl, ctx) {
    };

    update = function(ctrl, ctx) {
		// ベース表示（モード表示更新）
        base_layers[2].text = "Mode=" + string(mode);
		
		// 行動順確認：このモード中は “G禁止” “ユニットメニュー禁止”
        if (mode == "TURN_ORDER") {
            // ここでは overlay（OverlayTurnOrder）が入力を受ける想定
            // Esc/T で閉じたら overlays.pop される → 下で検出して戻す
        } else {
            // UNIT_MENU / BOARD_SELECT のときだけ
            if (keyboard_check_pressed(ord("T"))) {
                _enter_turn_order(ctrl, ctx);
                // ここで早期returnしてもいいが、下のPhaseBase.updateに任せる
            }

            // 全体メニューのトグル（G）
            if (keyboard_check_pressed(ord("G"))) {
                // “上にブロッキングoverlayが出てる時” はトグルさせない、などルールを追加しても良い
                _toggle_global_menu(ctrl, ctx);
            }

            // キャンセル：UNIT_MENU ⇄ BOARD_SELECT
            if (keyboard_check_pressed(ord("B"))) {
                if (mode == "UNIT_MENU") _switch_to_board_select(ctrl, ctx);
                else if (mode == "BOARD_SELECT") _switch_to_unit_menu(ctrl, ctx);
            }
        }
		
		_super_update(ctrl, ctx);
		
		// ----- TURN_ORDER overlay が閉じたら元モードへ -----
        if (mode == "TURN_ORDER") {
            // OverlayTurnOrderがpopされて overlays に存在しないなら戻る
            if (!obj_turn_ui_controller.status_mode) {
                _leave_turn_order(ctrl, ctx);
            }
        }

        // ----- UnitMenuからの依頼処理（中央集権でここがpushする） -----
        if (mode == "UNIT_MENU" && req_open_attack_list) {
            req_open_attack_list = false;
            // AttackListは UnitMenu の上に overlay する
            push_overlay(ctrl, ctx, new OverlayAttackList(actor_id));
        }
		
		// Un-flag "is_done" for BOARD_SELECT mode
		if (mode == "BOARD_SELECT") {
			is_done = false;
		}

        // ----- 手番終了 -----
        if (req_end_turn) {
            req_end_turn = false;

            // ここでUIを片付けておくと気持ちいい
            _clear_overlays(ctrl, ctx);

            ctx.turn_count += 1;
            is_done = true;
            result = "resume";
        }
        
		/*
		// 入力：overlayが無いときだけPhaseが受ける（blocks_inputの効果）
        var tgt = get_input_target();
        if (tgt == self && can_accept_input) on_input(ctrl, ctx);

        // overlay/actionの標準ルール
        _super_update(ctrl, ctx);

        // actionが空になってPhaseがdoneになったら手番終了
        if (is_done) {
            ctx.turn_count += 1;
            result = "resume"; // popされてRUNへ戻る
        }
		*/

        // 例：たまに勝利（デバッグ）
        //if (ctx.turn_count == 5) ctx.end_reason = "debug_victory";
    };
}