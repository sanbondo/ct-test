draw_set_alpha(alpha);

var w = card_w;
var h = card_h;

var sx = 0;
if (instance_exists(obj_turn_ui_controller)) {
    sx = obj_turn_ui_controller.scroll_x;
}

var px = x + sx;
var py = y;

var w = 96;
var h = 28;

// default
draw_set_color(c_gray);

if (!is_undefined(entry)) {

    // ★イベントカードは背景色を固定で変える（最優先）
    if (!is_undefined(entry.KIND) && entry.KIND == "EVENT") {
        draw_set_color(c_yellow); // 好みで。c_orangeでもOK
    }
    else {
        // UNITカード：TEAMで色分け（今のまま）
        if (entry.TEAM == "ALLY") {
            draw_set_color(c_blue);
        }
        else if (entry.TEAM == "ENEMY") {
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

draw_rectangle(px - w * 0.5, py - h * 0.5, px + w * 0.5, py + h * 0.5, false);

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