/// objBattleController : Draw GUI

// 背景を軽く
draw_set_alpha(0.15);
draw_rectangle(0, 0, display_get_gui_width(), display_get_gui_height(), false);
draw_set_alpha(1);

// 現在のPhaseを描く（base + overlays）
var ph = peek_phase();
if (!is_undefined(ph)) {
    ph.draw(self, global.ctx);
}

// 右下にデバッグ
draw_text(display_get_gui_width() - 220, display_get_gui_height() - 40,
    "turn=" + string(global.ctx.turn_count) + " reason=" + string(global.ctx.end_reason));