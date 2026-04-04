// controller scroll offset
var sx = 0;
var bx = 0;
var fade_w = 60; // フェード幅(px) ここを好みで調整

if (instance_exists(obj_turn_ui_controller)) {
    var ctrl = obj_turn_ui_controller;
    sx = ctrl.scroll_x;
    bx = ctrl.base_x;     // 境界
    // fade_w を controller 側で持ちたいなら ctrl.fade_w でもOK
}

var px = x + sx;
var py = y;

// --- scroll fade factor (multiply) ---
// base_x より左: 0..1でフェードアウト
// base_x より右: 1でフェードイン（=そのまま）
var sf = 1;

if (px < bx) {
    // px==bx で 1、px<=bx-fade_w で 0 にしたい
    sf = (px - (bx - fade_w)) / fade_w; // 線形
    sf = clamp(sf, 0, 1);
} else {
    sf = 1;
}

// 既存の alpha と掛け算（上書きしない）
draw_set_alpha(alpha * sf);

var w = obj_turn_ui_controller.card_w;
var h = obj_turn_ui_controller.card_h;

// default
draw_set_color(c_gray);

if (!is_undefined(entry)) {

    // ★イベントカードは背景色を固定で変える（最優先）
	if (entry.entryType == ENTRY_TYPE_EVENT) {
        draw_set_color(c_yellow); // 好みで。c_orangeでもOK
    }
    else {
        // UNITカード：TEAMで色分け（今のまま）
		var instanceId = entry.payload.instanceId;
		var unit = global.BattleRuntime.units.get(instanceId);
		label = unit.unitId;
		sprite = global.ImageMasterDB.get(string("icon_{0}", label)).spriteId;
        if (unit.team == "PLAYER") {
            draw_set_color(c_blue);
        }
        else if (unit.team == "ENEMY") {
            draw_set_color(c_red);
        }
    }
}

// highlight if selected (status mode)
var selected = false;
if (instance_exists(obj_turn_ui_controller)) {
    var ctrl = obj_turn_ui_controller;
    selected = ctrl.status_mode && (list_index == ctrl.sel_index);
}

// draw_rectangle(px - w * 0.5, py - h * 0.5, px + w * 0.5, py + h * 0.5, false);
draw_sprite_ext(sprite, 0, px, py, 2, 2, 0, c_white, alpha * sf);

if (selected) {
    draw_set_color(c_white);
    // 太枠っぽく2回描く（簡易）
    draw_rectangle(px - w * 0.5 - 2, py - h * 0.5 - 2, px + w * 0.5 + 2, py + h * 0.5 + 2, true);
}

// label
draw_set_color(c_white);
draw_text(px - w * 0.4, py - 6, string("{0}: {1}", list_index + 1, label));

draw_set_alpha(1);

depth = list_index;