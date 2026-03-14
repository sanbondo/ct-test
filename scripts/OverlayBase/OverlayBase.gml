// ---------------------------
// Overlay (上に重なるUI)
// ---------------------------
function OverlayBase(_name) constructor {
    name = _name;
    blocks_input = true;
    is_done = false;
    result = "";

    _super_enter = function(ctrl, ctx) { LOG("Overlay ENTER: " + name); };
    _exit  = function(ctrl, ctx) { LOG("Overlay EXIT : " + name); };
	
	is_active  = true;  // 入力と更新を受けるか
    is_visible = true;  // 描画するか（残したいなら true のまま）
	
	// ★結果返却（ActionやUIRouteが拾う）
	has_result   = false;
	result_kind  = "";        // "ok" / "cancel" など
	result_value = undefined; // 選択値など

    _super_update = function(ctrl, ctx) {
        // デフォルトは即終了しない
    };

    _super_draw = function(ctrl, ctx) {
        // デフォルトは何もしない
    };

    _super_on_input = function(ctrl, ctx) {
        // デフォルトは何もしない
    };
}