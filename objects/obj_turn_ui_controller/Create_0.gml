cards_by_id = ds_map_create(); // key: "TURN_ID" (string) -> card instance id
pool = ds_list_create();       // reusable card instances

// Layout
max_visible = 10; 
N = 20;
base_x = 120;
base_y = 64 + 600;
gap_x = 110;

// --- card visual size (for scroll bar length calc etc.) ---
card_w = 96;
card_h = 28;

// --- scroll state ---
scroll_x = 0;              // 現在スクロール量（0が通常）
scroll_v = 0;              // 慣性速度(px/sec)
scroll_accel = 4200;       // 押してる間の加速度(px/sec^2)
scroll_max_v = 2400;       // 最高速度(px/sec)
scroll_friction = 5200;    // 離したときの減速(px/sec^2)

// “ホールド”している間だけスクロール有効（キーは好きに変更）
scroll_hold_key = vk_shift;

// リセット（キャンセル）で0に戻すduration（秒）
scroll_return_dur = 0.25;
scroll_return_t = 0;
scroll_return_from = 0;

// スクロール中（or 慣性で動いている）判定閾値
scroll_active_eps = 5;     // px/sec

// 並び替え（update_cards）をスクロール中に止めるための保留
pending_entries = undefined;
prev_hold = false;

// Scrollbar placement (GUI想定)
bar_y = base_y + 26;
bar_h = 6;

off_left_x  = base_x - gap_x;
off_right_x = base_x + gap_x * N + gap_x;

// Animation defaults (copied into cards on spawn/reuse)
card_lerp_pos = 0.25;
card_lerp_alpha = 0.25;

// Optional: debug
debug_ui = false;

// --- status view mode ---
status_mode = false;

// 選択位置（entriesのindex）
sel_index = 0;

// 選択ハイライト表示のため、現在表示中entriesを保持（最新プレビュー）
current_entries = [];

// 画面内に収めるためのマージン
ensure_margin = 12;

// トグルキー（例：TabでON/OFF）
status_toggle_key = vk_tab;

/// -------------------------------------------------------
/// Method: slot_x(i)
/// -------------------------------------------------------
function slot_x(_i) {
    return base_x + gap_x * _i;
}

/// -------------------------------------------------------
/// Method: acquire_card()
/// returns an instance id of obj_turn_card
/// -------------------------------------------------------
function acquire_card() {
    var card;
    if (ds_list_size(pool) > 0) {
        card = ds_list_find_value(pool, ds_list_size(pool) - 1);
        ds_list_delete(pool, ds_list_size(pool) - 1);
    } else {
        card = instance_create_layer(off_left_x, base_y, "UI", obj_turn_card);
		card.card_w = card_w;
		card.card_h = card_h;
    }

    // Reset to a neutral pooled state
    card.x = off_left_x;
    card.y = base_y;
    card.alpha = 0;

    card.tx = card.x;
    card.ty = card.y;
    card.talpha = 0;

    card.pending_release = false;
    card.release_key = "";

    card.lerp_pos = card_lerp_pos;
    card.lerp_alpha = card_lerp_alpha;

    return card;
}

/// -------------------------------------------------------
/// Method: release_card(card_instance_id, key_str)
/// Called by cards when fade-out completed.
/// -------------------------------------------------------
function release_card(_card_id, _key_str) {
    if (ds_map_exists(cards_by_id, _key_str)) {
        ds_map_delete(cards_by_id, _key_str);
    }

    // Park off-screen and invisible
    _card_id.x = off_right_x;
    _card_id.y = base_y;
    _card_id.alpha = 0;
    _card_id.tx = _card_id.x;
    _card_id.ty = _card_id.y;
    _card_id.talpha = 0;

    _card_id.pending_release = false;
    _card_id.release_key = "";

    ds_list_add(pool, _card_id);

    if (debug_ui) {
        show_debug_message("-- released card key=" + _key_str + " pool=" + string(ds_list_size(pool)));
    }
}

/// -------------------------------------------------------
/// Method: update_cards(entries_after)
/// entries_after: array of structs {TURN_ID, NAME, ...}
/// -------------------------------------------------------
function update_cards(_entries_after) {
    var after_set = ui_turn__after_set(_entries_after);

    // 1) Fade-out cards that are no longer in range (current - after)
    var current_keys = ui_turn__map_keys_to_array(cards_by_id);

    for (var i = 0; i < array_length(current_keys); i++) {
        var key = current_keys[i];
        if (!ds_map_exists(after_set, key)) {
            var card = ds_map_find_value(cards_by_id, key);

            var go_left = (card.list_index == 0); // top card in the *previous* list

			card.tx = go_left ? (off_left_x - gap_x) : off_right_x; // slide left further than off_left_x
			card.ty = base_y;
			card.talpha = 0;

			card.pending_release = true;
			card.release_key = key;
        }
    }

    // 2) Place / create cards for after list (left->right)
    for (var i = 0; i < array_length(_entries_after); i++) {
        var entry = _entries_after[i];
        var key2 = string(entry.KEY);
        var target_x = slot_x(i);

        if (ds_map_exists(cards_by_id, key2)) {
            // existing card: move
            var card2 = ds_map_find_value(cards_by_id, key2);
            card2.tx = target_x;
            card2.ty = base_y;
            card2.talpha = 1;

            // label update (in case)
            card2.label = entry.NAME;
			card2.entry = entry;

            card2.pending_release = false;
            card2.release_key = "";
			card2.list_index = i;
        } else {
            // new card: acquire from pool or create
            var cnew = acquire_card();

            cnew.turn_id_str = key2;
            cnew.label = entry.NAME;
			cnew.entry = entry;

            // Spawn slightly to the right of final slot
			var spawn_x = 1300; //target_x + gap_x;   // one slot width to the right

			cnew.x = spawn_x;
			cnew.y = base_y;
			cnew.alpha = 0;

			cnew.tx = target_x;
			cnew.ty = base_y;
			cnew.talpha = 1;

            cnew.tx = target_x;
            cnew.ty = base_y;
            cnew.talpha = 1;

            cnew.pending_release = false;
            cnew.release_key = "";
			cnew.list_index = i;

            ds_map_set(cards_by_id, key2, cnew);
        }
    }

    ds_map_destroy(after_set);

    if (debug_ui) {
        show_debug_message("-- update_cards: active=" + string(ds_map_size(cards_by_id)) + " pool=" + string(ds_list_size(pool)));
        show_debug_message(ui_turn__entries_to_ids(_entries_after));
    }
}


/// -------------------------------------------------------
/// helper: get_total_cards()
/// - “最大カード数”をどう定義するか
///   ここでは「現在プレビューで管理しているカード枚数」
///   (= cards_by_id の数) を total とする
/// -------------------------------------------------------
function get_total_cards() {
    return ds_map_size(cards_by_id);
}

/// -------------------------------------------------------
/// helper: get_scroll_limits()
/// returns {MIN, MAX}
/// -------------------------------------------------------
function get_scroll_limits() {
    var total = get_total_cards();

    // total <= max_visible ならスクロール不要
    if (total <= max_visible) return { MIN: 0, MAX: 0 };

    // (total - max_visible)スロット分だけ左に流せる
    var min_scroll = - (total - max_visible) * gap_x;
    return { MIN: min_scroll, MAX: 0 };
}

/// -------------------------------------------------------
/// helper: clamp_scroll()
/// -------------------------------------------------------
function clamp_scroll() {
    var lim = get_scroll_limits();
    scroll_x = clamp(scroll_x, lim.MIN, lim.MAX);

    // 端にぶつかったら速度も殺す（変な跳ね返り防止）
    if (scroll_x == lim.MIN && scroll_v < 0) scroll_v = 0;
    if (scroll_x == lim.MAX && scroll_v > 0) scroll_v = 0;
}

/// -------------------------------------------------------
/// API: request_update(entries)
/// - スクロール中なら update_cards を保留して “止める”
/// - スクロールしてないなら即 update_cards
/// -------------------------------------------------------
request_update = function(_entries) {
    // 最新entriesは常に保持（スクロール/選択の基準）
    current_entries = _entries;

    // status_mode中は “止めない” （選択とズレるのが一番ストレス）
    if (status_mode) {
        update_cards(_entries);
        pending_entries = undefined;
        return;
    }

    // それ以外は、スクロール中なら保留（従来通り）
    var scrolling = (abs(scroll_v) > scroll_active_eps) || (abs(scroll_x) > 0.5) || keyboard_check(scroll_hold_key) || (scroll_return_t > 0);

    if (scrolling) {
        pending_entries = _entries; // 最新だけ保持
    } else {
        update_cards(_entries);
        pending_entries = undefined;
    }
};

/// -------------------------------------------------------
/// API: cancel_scroll()
/// - 0に duration で戻す（瞬間ではない）
/// -------------------------------------------------------
cancel_scroll = function() {
    scroll_return_from = scroll_x;
    scroll_return_t = scroll_return_dur;
    scroll_v = 0; // 慣性停止
};


function ensure_selected_visible() {
    var total = get_total_cards();
    if (total <= 0) return;

    // 可視領域（スクロール0基準のX）
    var left_vis  = base_x - card_w * 0.5 + ensure_margin;
    var right_vis = base_x + (max_visible - 1) * gap_x + card_w * 0.5 - ensure_margin;

    // 選択カードの“通常位置”（scroll無し）
    var x0 = base_x + sel_index * gap_x;

    // 現在スクロール適用後の位置
    var x_now = x0 + scroll_x;

    // 左に外れてる → 右へ戻す（scroll_x を増やす）
    if (x_now < left_vis) {
        scroll_x += (left_vis - x_now);
        scroll_v = 0;
        scroll_return_t = 0;
    }
    // 右に外れてる → 左へ寄せる（scroll_x を減らす）
    else if (x_now > right_vis) {
        scroll_x -= (x_now - right_vis);
        scroll_v = 0;
        scroll_return_t = 0;
    }

    // clamp
    clamp_scroll();
}