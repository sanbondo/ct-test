var dt = 1 / room_speed;

// --- toggle status mode ---
if (keyboard_check_pressed(status_toggle_key)) {
    status_mode = !status_mode;

    if (status_mode) {
        // ON時：選択は先頭に（好みで現在の先頭を維持でもOK）
        sel_index = clamp(sel_index, 0, max(0, get_total_cards() - 1));
        // スクロールは維持（選択で自動スクロールするので）
    } else {
        // OFF時：スクロールを戻す
		sel_index = 0;
        cancel_scroll();
    }
}

// --- ESC to exit status mode + reset scroll ---
if (status_mode && keyboard_check_pressed(vk_escape)) {
    status_mode = false;
	sel_index = 0;
    cancel_scroll();
}


if (status_mode) {
    var total = get_total_cards();
    if (total > 0) {
        if (keyboard_check_pressed(vk_left) || gamepad_axis_value(0, gp_axisrh) > 0.5)  sel_index = max(0, sel_index - 1);
        if (keyboard_check_pressed(vk_right) || gamepad_axis_value(0, gp_axisrh) < -0.5) sel_index = min(total - 1, sel_index + 1);

        // 選択が見えるように自動スクロール
        ensure_selected_visible();
    }

    // status_mode中は「ホールドスクロール」や「ホールド解除オートリセット」は無効化したいならここで return してOK
    // ただし慣性/戻り(tween)だけは走らせたい場合はreturnしない
}


// 1) 押してる間だけスクロール（例：SHIFTホールド）
var hold = keyboard_check(vk_shift) || abs(gamepad_axis_value(0, gp_axisrh)) > 0.5;

// ★ホールド開始したら “戻り中” を即キャンセルして操作を優先
if (hold && scroll_return_t > 0) {
    scroll_return_t = 0;
    // 戻り中に残っていた速度は好みだが、基本0でOK
    scroll_v = 0;
}

// ★ホールド解除の瞬間に必ずオートリセット開始
if (prev_hold && !hold) {
    cancel_scroll();
}

prev_hold = hold;

// 左右入力（例）
var dir = 0;
if (keyboard_check(ord("A")) || keyboard_check(vk_right) || gamepad_axis_value(0, gp_axisrh) > 0.5) dir -= 1;
if (keyboard_check(ord("D")) || keyboard_check(vk_left) || gamepad_axis_value(0, gp_axisrh) < -0.5) dir += 1;



// 3) 慣性/加速
if (scroll_return_t > 0) {
    // durationで 0 へ戻す（ease-out気味）
    var t = 1 - (scroll_return_t / scroll_return_dur); // 0..1
    // smoothstep
    var s = t * t * (3 - 2 * t);
    scroll_x = lerp(scroll_return_from, 0, s);

    scroll_return_t -= dt;
    if (scroll_return_t <= 0) {
        scroll_return_t = 0;
        scroll_x = 0;
    }
} else {
    if (hold && dir != 0) {
        // 押している間は加速
        scroll_v += dir * scroll_accel * dt;
        scroll_v = clamp(scroll_v, -scroll_max_v, scroll_max_v);
    } else {
        // 離したら摩擦で減速
        if (scroll_v != 0) {
            var dec = scroll_friction * dt;
            if (abs(scroll_v) <= dec) scroll_v = 0;
            else scroll_v -= sign(scroll_v) * dec;
        }
    }

    // 速度を位置へ
    scroll_x += scroll_v * dt;
}

// 4) clamp
clamp_scroll();

// 5) スクロールが止まったら、保留していた update を適用
var now_scrolling = hold || (abs(scroll_v) > scroll_active_eps) || (scroll_return_t > 0);

if (!now_scrolling && !is_undefined(pending_entries)) {
    update_cards(pending_entries);
    pending_entries = undefined;
    if (debug_ui) show_debug_message("-- pending update applied");
}