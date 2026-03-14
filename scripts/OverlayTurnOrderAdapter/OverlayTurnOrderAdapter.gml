function OverlayTurnOrderAdapter() : OverlayBase("OverlayTurnOrderAdapter") constructor {
    blocks_input = true;

    // Routeがpushされた瞬間に呼ばれる
    _enter = function(ctrl, ctx) {
        // 開く
		oCursor.status = e__Cursor_Status.Active;
    };

    update = function(ctrl, ctx) {
        // controllerが勝手に閉じたら、Routeに「閉じたい」意思を返す
        if (!obj_turn_ui_controller.status_mode) {
            has_result = true;
            result_kind = "cancel";   // Route側で pop_route させる
            result_value = undefined;
            return;
        }

        // もしTURN画面内で独自入力処理が必要ならここでcontrollerへ渡す
        // obj_turn_ui_controller.step_input();
    };

    _exit = function(ctrl, ctx) {
        // 閉じる（pop_routeのときに必ず呼ばれる）
        obj_turn_ui_controller.status_mode = false; // 可能なら close()
    };

    draw = function(ctrl, ctx) {
        // 描画は controller がやるならここでは何もしない
        // controller.draw_gui() をここで呼ぶ設計でもいいが、
        // 基本は controller の Draw GUI イベントで描く方が自然
    };
}