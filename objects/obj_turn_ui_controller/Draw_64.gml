var total = get_total_cards();
var lim = get_scroll_limits();

// “スクロール中だけ表示” 判定
var hold = keyboard_check(vk_shift);
var scrolling = status_mode || hold || (abs(scroll_v) > scroll_active_eps) || (scroll_return_t > 0) || (abs(scroll_x) > 0.5);

if (!scrolling) exit;


// バーの描画範囲（カード列の見える幅に合わせる）
var bar_x0 = base_x - card_w * 0.5;
var bar_x1 = base_x + (max_visible - 1) * gap_x + card_w * 0.5;
var bar_w = bar_x1 - bar_x0;

// 背景
draw_set_alpha(1);
draw_set_color(c_dkgray);
draw_rectangle(bar_x0, bar_y, bar_x1, bar_y + bar_h, false);

// total<=max_visible ならつまみ不要（全部見えてる）
if (total > max_visible) {
    // “見えている割合”
    var ratio = max_visible / total;
    var thumb_w = max(12, bar_w * ratio);

    // scroll_x を 0..1 に正規化（0=先頭、1=末尾）
    var denom = (lim.MAX - lim.MIN); // 0 - (負) = 正
    var u = (scroll_x - lim.MIN) / denom; // lim.MIN..0 => 0..1
    u = clamp(u, 0, 1);
	
	// ★向きを反転：先頭が右、末尾が左
	u = 1 - u;

    var thumb_x = bar_x0 + (bar_w - thumb_w) * u;

    draw_set_color(c_ltgray);
    draw_rectangle(thumb_x, bar_y, thumb_x + thumb_w, bar_y + bar_h, false);
}
draw_set_color(c_white);