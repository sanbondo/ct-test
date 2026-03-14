/// ActionPlayerTurnRoot
/// - UnitMenuを開く（Route）
/// - 結果に応じて Move/Attack/Board/TurnOrder を push_route する
/// - 手番終了が決まったら phase.req_end_turn を立てて終了

function ActionPlayerTurnRoot(_actor_id) : ActionBase("ActionPlayerTurnRoot") constructor {
    actor_id = _actor_id;

    // route名（ミス防止）
    ROUTE_UNIT  = "UNIT_MENU";
    ROUTE_BOARD = "BOARD_SELECT";
    ROUTE_TURN  = "TURN_ORDER";
    ROUTE_GLOB  = "GLOBAL_MENU";
    ROUTE_ATK   = "ATTACK_LIST";
    ROUTE_MOVE  = "MOVE_TARGET";

    // 内部ステート（今は最小）
    started = false;

    _ensure_unit_menu = function(ctrl, ctx, phase) {
        // ✅ どこかに存在していれば作らない
	    if (phase.ui.has_route(ROUTE_UNIT)) return;

	    phase.ui.push_route(
	        ctrl, ctx,
	        ROUTE_UNIT,
	        new OverlayUnitMenu(actor_id),
	        { underlay: "keep", cancel: "delegate", auto_pop_on_result: false }
	    );
    };

    _top_route_name = function(phase) {
        var r = phase.ui.peek_route();
        if (is_undefined(r)) return "(none)";
        return r.name;
    };

    _in_turn_order = function(phase) {
        var r = phase.ui.peek_route();
        return (!is_undefined(r) && r.name == ROUTE_TURN);
    };

    _toggle_turn_order = function(ctrl, ctx, phase) {
        var r = phase.ui.peek_route();
        if (!is_undefined(r) && r.name == ROUTE_TURN) {
			show_debug_message("POPPING ROUTE_TURN...");
            phase.ui.pop_route(ctrl, ctx);
        } else {
            // 下を凍結して行動順を出す
            phase.ui.push_route(
                ctrl, ctx,
                ROUTE_TURN,
                new OverlayTurnOrderAdapter(),
                { underlay: "suspend", cancel: "pop_route" }
            );
        }
    };

    _toggle_global = function(ctrl, ctx, phase) {
        if (_in_turn_order(phase)) return; // TURN_ORDER中は禁止

        var r = phase.ui.peek_route();
        if (!is_undefined(r) && r.name == ROUTE_GLOB) {
			show_debug_message("POPPING ROUTE GLOB...");
            phase.ui.pop_route(ctrl, ctx);
        } else {
            phase.ui.push_route(
                ctrl, ctx,
                ROUTE_GLOB,
                new OverlayGlobalMenu(),
                { underlay: "suspend", cancel: "pop_route" }
            );
        }
    };

    _open_attack_list = function(ctrl, ctx, phase) {
        if (_in_turn_order(phase)) return;

        phase.ui.push_route(
            ctrl, ctx,
            ROUTE_ATK,
            new OverlayAttackList(actor_id),
            { underlay: "suspend", cancel: "pop_route" }
        );
    };

    _open_move_target = function(ctrl, ctx, phase) {
        if (_in_turn_order(phase)) return;

        phase.ui.push_route(
            ctrl, ctx,
            ROUTE_MOVE,
            new OverlaySlideDialog("Move", "Pick destination (mock)  Esc=Back"),
            { underlay: "suspend", cancel: "pop_route" }
        );
    };

    _consume_unit_menu = function(ctrl, ctx, phase) {
        var r = phase.ui.peek_route();
        if (is_undefined(r) || r.name != ROUTE_UNIT) return;

        if (!r.done) return;

        // consume
        var kind = r.result_kind;
        var val  = r.result_value;
        r.done = false;

        if (kind == "cancel") {
            // あなたの要件：キャンセルで盤面選択へ（メニュー非表示でボード）
            //_toggle_board(ctrl, ctx, phase, "hide");
			phase.push_action(ctrl, ctx, new ActionBoard(phase.actor_id));
			return;
        }

        if (kind == "ok") {
            switch (val) {
				case "Move":
					phase.push_action(ctrl, ctx, new ActionMoveRoot(phase.actor_id));
					r.result_kind = "";
					r.result_value = undefined;
					r.has_result = false;
					break;
				
                case "Attack":
                    //_open_attack_list(ctrl, ctx, phase);
                    break;
					
                case "Skill":
                    show_debug_message("Add HASTE to self");
					var entry = ctx.next_entry;
					var unit_id = entry.payload.instanceId;
					
					// create effect
					var effectId = "HASTE_ADD_SELF";
					var effectRuntime = new EffectRuntime(effectId, unit_id);
					effectRuntime.targetType = TARGET_TYPE_UNITS;
					effectRuntime.targetInstanceIds = [unit_id];
					global.BattleRuntime.effects.add(effectRuntime);
					
					var effect = global.EffectDB.get(effectId);
					var entries = effect.effectGroups;
					show_debug_message("LABEL: {0}", entries.get_text());
					
					// create end event
					global.BattleRuntime.events.add_effect(effectRuntime);
					show_debug_message("RESULT");
					show_debug_message(global.BattleRuntime.events.data);
					
					phase.req_end_turn = true;
                    is_done = true;
					//_open_move_target(ctrl, ctx, phase);
                    break;
                case "Wait":
                    phase.req_end_turn = true; // Phaseへ手番終了通知
                    is_done = true;            // root action終了
                    break;
            }
        }
    };

    _enter = function(ctrl, ctx, phase) {
        _super_enter(ctrl, ctx, phase);
        started = true;

        // デフォルトでUnitMenu
        _ensure_unit_menu(ctrl, ctx, phase);
    };

    update = function(ctrl, ctx, phase) {
        // --- グローバルショートカット（Phaseから移植） ---
        if (keyboard_check_pressed(ord("T"))) _toggle_turn_order(ctrl, ctx, phase);
        if (keyboard_check_pressed(ord("G"))) _toggle_global(ctrl, ctx, phase);

        // --- UnitMenu結果を処理 ---
        _consume_unit_menu(ctrl, ctx, phase);
		
        // 手番終了フラグが立っていたら終了（Phaseが処理）
        if (phase.req_end_turn) {
            is_done = true;
        }
    };

    _exit = function(ctrl, ctx, phase) {
        // 手番終了時：UIをどこまで片付けるかは好み
        // ここでは「UNIT_MENUまで戻す」だけやる（上に載ってるrouteをpop）
        while (!is_undefined(phase.ui.peek_route()) && phase.ui.peek_route().name != ROUTE_UNIT) {
			show_debug_message("POPPING {0}...", phase.ui.peek_route().name);
            phase.ui.pop_route(ctrl, ctx);
        }

        _super_exit(ctrl, ctx, phase);
    };
}