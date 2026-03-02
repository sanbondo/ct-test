/// @description Insert description here
// You can write your code in this editor

/// =========================================
/// Effect rule table + BUFF_ID-based scheduler
/// =========================================
/// 方針:
/// - Schedulerイベントは必ず BUFF_ID を持つ（開始/終了を対応づけ）
/// - EFFECTごとのルール表 EFFECT_RULES を作り、apply/remove を委譲
/// - state は「有効なバフ一覧(active_buffs)」を持ち、effective speedはそこから計算
/// - 重ね掛け/解除順で壊れないよう、解除は BUFF_ID 指定で確実に外す

/// =========================
/// Clone helpers (deep copy)
/// =========================

function _effects_clone(_effects) {
    if (is_undefined(_effects)) return [];
    var out = array_create(array_length(_effects));
    for (var i = 0; i < array_length(_effects); i++) out[i] = _effects[i];
    return out;
}

function _unit_clone(_u) {
    return {
        ID: _u.ID,
        TEAM: _u.TEAM,
        NAME: _u.NAME,
        CT: _u.CT,
        SPEED: _u.SPEED,
        BASE_SPEED: _u.BASE_SPEED,
        EFFECTS: _effects_clone(_u.EFFECTS),
    };
}

function units_clone(_units) {
    var out = array_create(array_length(_units));
    for (var i = 0; i < array_length(_units); i++) out[i] = _unit_clone(_units[i]);
    return out;
}

function _payload_clone(_p) {
    if (is_undefined(_p)) return {};
    var out = {};
    var keys = variable_struct_get_names(_p);
    for (var i = 0; i < array_length(keys); i++) {
        var k = keys[i];
        out[$ k] = _p[$ k];
    }
    return out;
}

function _event_clone(_ev) {
    return {
        SCOPE: _ev.SCOPE,
        REMAINING: _ev.REMAINING,
        TYPE: _ev.TYPE,
        BUFF_ID: _ev.BUFF_ID,
        PAYLOAD: _payload_clone(_ev.PAYLOAD),
    };
}

function scheduler_clone(_sched) {
    var out = array_create(array_length(_sched));
    for (var i = 0; i < array_length(_sched); i++) out[i] = _event_clone(_sched[i]);
    return out;
}

/// =========================
/// Buff state (preview-only)
/// =========================
/// state は preview 用の「現在有効なバフ(active_buffs)」を保持
function state_init_for_units(_units) {
    // UNIT_SEQ[unit_id] = そのユニットが何回行動したか（実戦の累積）
    // 次の行動に付けるKEYは (unit_id):(UNIT_SEQ[unit_id] + 1)
    var max_id = -1;
    for (var i = 0; i < array_length(_units); i++) {
        max_id = max(max_id, _units[i].ID);
    }

    var seq = array_create(max_id + 1, 0);

    return {
        ACTIVE_BUFFS: [],
        UNIT_SEQ: seq,
		NEXT_EVENT_SERIAL: 1,
    };
}

/// active_buffs の操作
function state_add_buff(_state, _buff, debug=false) {
    // 同じBUFF_IDが既にあれば入れ替え（安全策）
    for (var i = 0; i < array_length(_state.ACTIVE_BUFFS); i++) {
        if (_state.ACTIVE_BUFFS[i].BUFF_ID == _buff.BUFF_ID) {
            _state.ACTIVE_BUFFS[i] = _buff;
            if (debug) show_debug_message("-- state_add_buff: replaced BUFF_ID=" + string(_buff.BUFF_ID));
            return;
        }
    }
    array_push(_state.ACTIVE_BUFFS, _buff);
    if (debug) show_debug_message("-- state_add_buff: added BUFF_ID=" + string(_buff.BUFF_ID));
}

function state_remove_buff(_state, _buff_id, debug=false) {
    for (var i = array_length(_state.ACTIVE_BUFFS) - 1; i >= 0; i--) {
        if (_state.ACTIVE_BUFFS[i].BUFF_ID == _buff_id) {
            array_delete(_state.ACTIVE_BUFFS, i, 1);
            if (debug) show_debug_message("-- state_remove_buff: removed BUFF_ID=" + string(_buff_id));
            return true;
        }
    }
    if (debug) show_debug_message("-- state_remove_buff: not found BUFF_ID=" + string(_buff_id));
    return false;
}

function state_get_buff(_state, _buff_id) {
    for (var i = 0; i < array_length(_state.ACTIVE_BUFFS); i++) {
        if (_state.ACTIVE_BUFFS[i].BUFF_ID == _buff_id) return _state.ACTIVE_BUFFS[i];
    }
    return undefined;
}

function state_clone(_state) {
	var array = array_create(array_length(_state.UNIT_SEQ));
	array_copy(array, 0, _state.UNIT_SEQ, 0, array_length(_state.UNIT_SEQ))
    var out = { ACTIVE_BUFFS: [], UNIT_SEQ: array };

    for (var i = 0; i < array_length(_state.ACTIVE_BUFFS); i++) {
        var b = _state.ACTIVE_BUFFS[i];
        array_push(out.ACTIVE_BUFFS, {
            BUFF_ID: b.BUFF_ID,
            EFFECT: b.EFFECT,
            SCOPE: b.SCOPE,
            PAYLOAD: _payload_clone(b.PAYLOAD),
        });
    }
	
	out.NEXT_EVENT_SERIAL = _state.NEXT_EVENT_SERIAL;

    return out;
}

/// =========================
/// EFFECT rule table
/// =========================
/// ルール表: EFFECT名 → { on_apply(state, payload), on_remove(state, payload), get_speed_mult(unit, state, payload) }
///
/// 注意:
/// - stateへの反映は「ACTIVE_BUFFSに追加/削除」だけに統一してもOKだが、
///   将来 speed 以外(ATK, DEFなど)を増やすなら、ここで状態の集計キャッシュを作っても良い。
/// - ここでは speed への影響を get_speed_mult で返す方式にする。
///
/// 例: TEAM_HASTE は TEAM一致のunitに MULT を掛ける
global.EFFECT_RULES = {
    TEAM_HASTE: {
        // 付与時/解除時に何かキャッシュしたいならここで。今はactive_buffsだけで十分。
        on_apply: function(_units, _state, _buff, debug=false) {
			if (debug) show_debug_message("!!! TEAM_HASTE APPLIED for {0} !!!", _buff.PAYLOAD.TEAM);
		},
        on_remove: function(_units, _state, _buff, debug=false) {
			if (debug) show_debug_message("!!! TEAM_HASTE REMOVED for {0} !!!", _buff.PAYLOAD.TEAM);
		},
        get_speed_mult: function(_u, _state, _buff) {
            // _buff.PAYLOAD: { TEAM:"ALLY", MULT:1.5 }
            if (!is_undefined(_buff.PAYLOAD.TEAM) && _u.TEAM == _buff.PAYLOAD.TEAM) {
                return _buff.PAYLOAD.MULT;
            }
            return 1.0;
        }
    },

    UNIT_HASTE: {
        // _buff.PAYLOAD: { UNIT_ID:0, MULT:1.5 }
        on_apply: function(_units, _state, _buff, debug=false) {
			if (debug) show_debug_message("!!! UNIT_HASTE APPLIED FOR UNIT_ID {0} !!!", _buff.PAYLOAD.UNIT_ID);
		},
        on_remove: function(_units, _state, _buff, debug=false) {
			if (debug) show_debug_message("!!! UNIT_HASTE REMOVED FOR UNIT_ID {0} !!!", _buff.PAYLOAD.UNIT_ID);
		},
        get_speed_mult: function(_u, _state, _buff) {
            if (!is_undefined(_buff.PAYLOAD.UNIT_ID) && _u.ID == _buff.PAYLOAD.UNIT_ID) {
                return _buff.PAYLOAD.MULT;
            }
            return 1.0;
        }
    }
};

function get_effect_rule(_effect) {
    if (is_undefined(global.EFFECT_RULES)) return undefined;
    if (!variable_struct_exists(global.EFFECT_RULES, _effect)) return undefined;
    return global.EFFECT_RULES[$ _effect];
}

/// =========================
/// Effective stat calculation
/// =========================

function get_effective_speed(_u, _state) {
    var spd = _u.BASE_SPEED;
    var mult = 1.0;

    // ACTIVE_BUFFS を走査して乗算
    for (var i = 0; i < array_length(_state.ACTIVE_BUFFS); i++) {
        var b = _state.ACTIVE_BUFFS[i];
        var rule = get_effect_rule(b.EFFECT);
        if (!is_undefined(rule)) {
            mult *= rule.get_speed_mult(_u, _state, b);
        }
    }

    spd *= mult;

    if (spd < 1) spd = 1;
    return spd;
}

/// =========================
/// Tie-break (CT desc, SPD desc, ID asc)
/// =========================

function pick_actor_with_state(_cands, _state) {
    var best = _cands[0];

    for (var i = 1; i < array_length(_cands); i++) {
        var u = _cands[i];

        if (u.CT > best.CT) best = u;
        else if (u.CT == best.CT) {
            var spd_u = get_effective_speed(u, _state);
            var spd_b = get_effective_speed(best, _state);

            if (spd_u > spd_b) best = u;
            else if (spd_u == spd_b) {
                if (u.ID < best.ID) best = u;
            }
        }
    }

    return best;
}

/// =========================
/// Scheduler: tick & due
/// =========================

function sched_tick(_sched, _actor) {
    for (var i = 0; i < array_length(_sched); i++) {
        var ev = _sched[i];

        var dec = false;
        switch (ev.SCOPE) {
            case "GLOBAL": dec = true; break;
            case "ALLY":   dec = (_actor.TEAM == "ALLY"); break;
            case "ENEMY":  dec = (_actor.TEAM == "ENEMY"); break;
            case "UNIT":   dec = (!is_undefined(ev.PAYLOAD.UNIT_ID) && _actor.ID == ev.PAYLOAD.UNIT_ID); break;
        }

        if (dec) ev.REMAINING -= 1;
    }
}

function sched_pop_due(_sched) {
    var due = [];
    var kept = [];

    for (var i = 0; i < array_length(_sched); i++) {
        var ev = _sched[i];
        if (ev.REMAINING <= 0) array_push(due, ev);
        else array_push(kept, ev);
    }

    return { DUE: due, KEPT: kept };
}

/// =========================
/// Apply events via rule table + BUFF_ID
/// =========================
/// Scheduler event format:
/// - TYPE: "BUFF_START" / "BUFF_END" / others...
/// - BUFF_ID: unique id
/// - PAYLOAD: at least { EFFECT:"TEAM_HASTE" (or UNIT_HASTE), ... }
///
/// BUFF_START: state.ACTIVE_BUFFS に {BUFF_ID, EFFECT, SCOPE, PAYLOAD} を追加
/// BUFF_END:   BUFF_ID をキーに state から削除（順序/重ね掛け安全）

function apply_due_events(_units, _state, _due_events, debug=false) {
    for (var i = 0; i < array_length(_due_events); i++) {
        var ev = _due_events[i];

        switch (ev.TYPE) {
            case "BUFF_START":
                if (is_undefined(ev.BUFF_ID)) {
                    if (debug) show_debug_message("!! BUFF_START missing BUFF_ID");
                    break;
                }
                if (is_undefined(ev.PAYLOAD) || is_undefined(ev.PAYLOAD.EFFECT)) {
                    if (debug) show_debug_message("!! BUFF_START missing PAYLOAD.EFFECT");
                    break;
                }

                var buff = {
                    BUFF_ID: ev.BUFF_ID,
                    EFFECT: ev.PAYLOAD.EFFECT,
                    SCOPE: ev.SCOPE,
                    PAYLOAD: ev.PAYLOAD
                };

                state_add_buff(_state, buff, debug);

                var rule_apply = get_effect_rule(buff.EFFECT);
                if (!is_undefined(rule_apply)) {
                    rule_apply.on_apply(_units, _state, buff, debug);
                } else if (debug) {
                    show_debug_message("!! Unknown EFFECT in BUFF_START: " + string(buff.EFFECT));
                }
            break;

            case "BUFF_END":
                if (is_undefined(ev.BUFF_ID)) {
                    if (debug) show_debug_message("!! BUFF_END missing BUFF_ID");
                    break;
                }

                var existing = state_get_buff(_state, ev.BUFF_ID);
                if (!is_undefined(existing)) {
                    var rule_remove = get_effect_rule(existing.EFFECT);
                    if (!is_undefined(rule_remove)) {
                        rule_remove.on_remove(_units, _state, existing, debug);
                    }
                }

                state_remove_buff(_state, ev.BUFF_ID, debug);
            break;

            case "EVENT_START":
                // 任意イベント（増援/天候など）
                if (debug) show_debug_message("-- EVENT_START fired (no-op in this demo)");
            break;
        }
    }
}

function make_event_entries_from_due(_due_events, _state) {
    var out = [];

    for (var i = 0; i < array_length(_due_events); i++) {
        var ev = _due_events[i];

        if (ev.TYPE == "CARD_EVENT") {
            var serial = _state.NEXT_EVENT_SERIAL;
            _state.NEXT_EVENT_SERIAL += 1;

            var eid = 0;
			if (variable_struct_exists(ev, "EVENT_ID")) eid = ev.EVENT_ID;

            var name = (!is_undefined(ev.PAYLOAD) && !is_undefined(ev.PAYLOAD.NAME)) ? ev.PAYLOAD.NAME : "EVENT";
            var team = (!is_undefined(ev.PAYLOAD) && !is_undefined(ev.PAYLOAD.TEAM)) ? ev.PAYLOAD.TEAM : "NEUTRAL";

            var key = "E:" + string(eid) + ":" + string(serial);

            array_push(out, {
                KEY: key,
                KIND: "EVENT",
                NAME: name,
                TEAM: team,
                EVENT_ID: eid,
            });
        }
    }

    return out;
}

/// =========================
/// CT step + scheduler progress
/// =========================

function step_one_with_scheduler(_units, _sched, _state, debug=false) {
    var eps = power(10, -6);

    // 1) ready
    var ready = [];
    for (var i = 0; i < array_length(_units); i++) {
        if (_units[i].CT >= 100 - eps) array_push(ready, _units[i]);
    }

    if (array_length(ready) == 0) {
        // 2) compute best_t using effective speed
        var best_t = power(10, 10);

        for (var i = 0; i < array_length(_units); i++) {
            var u = _units[i];
            var spd = get_effective_speed(u, _state);
            var t = (100 - u.CT) / spd;
            if (t < best_t) best_t = t;
        }

        // 3) advance CT
        for (var i = 0; i < array_length(_units); i++) {
            var u2 = _units[i];
            var spd2 = get_effective_speed(u2, _state);
            u2.CT += spd2 * best_t;
        }

        // 4) ready again
        ready = [];
        for (var i = 0; i < array_length(_units); i++) {
            if (_units[i].CT >= 100 - eps) array_push(ready, _units[i]);
        }
    }

    // 5) pick actor + consume CT
    var actor = pick_actor_with_state(ready, _state);

    // デバッグ用：この瞬間の有効速度を actor.SPEED に入れておく（preview表示用）
    actor.SPEED = get_effective_speed(actor, _state);

	// actor決定直後（actor.SPEEDを入れる直前でも後でもOK）
	var uid = actor.ID;

	// 次の行動番号（1-based）
	var next_n = _state.UNIT_SEQ[uid] + 1;

	// この行動の安定キー
	var action_key = string(uid) + ":" + string(next_n);

	// 実戦カウンタを進める（★ここが重要）
	_state.UNIT_SEQ[uid] = next_n;

    actor.CT -= 100;

    // 6) scheduler tick -> due -> apply
    sched_tick(_sched, actor);
    var popped = sched_pop_due(_sched);
    _sched = popped.KEPT;

    apply_due_events(_units, _state, popped.DUE, debug);

    // popped.DUE を作った直後にイベントカード化（★ここ）
	var event_entries = make_event_entries_from_due(popped.DUE, _state);

	// 既存のバフ適用など（今まで通り）
	apply_due_events(_units, _state, popped.DUE, debug);

	// 戻り値に EVENT_ENTRIES を追加
	return { ACTOR: actor, SCHED: _sched, STATE: _state, KEY: action_key, EVENT_ENTRIES: event_entries };
}

/// =========================
/// Preview order with scheduler + buffs
/// =========================

function preview_turn_entries(_units, _sched, _state, _N, debug=false) {
    var temp_units = units_clone(_units);
    var temp_sched = scheduler_clone(_sched);
    var temp_state = state_clone(_state);

    var entries = [];
    var guard = 0; // 念のため無限ループ対策

    while (array_length(entries) < _N && guard < 9999) {
        guard += 1;

        var r = step_one_with_scheduler(temp_units, temp_sched, temp_state, debug);
        temp_sched = r.SCHED;
        temp_state = r.STATE;

        // 1) まずイベントカードを割り込ませる（★順番は好みで変えてOK）
        if (!is_undefined(r.EVENT_ENTRIES)) {
            for (var j = 0; j < array_length(r.EVENT_ENTRIES); j++) {
                if (array_length(entries) >= _N) break;
                array_push(entries, r.EVENT_ENTRIES[j]);
            }
        }

        // 2) 次にユニットカード
        if (array_length(entries) < _N) {
            array_push(entries, {
                KEY: r.KEY,
                KIND: "UNIT",
                NAME: r.ACTOR.NAME,
                TEAM: r.ACTOR.TEAM,
                UNIT_ID: r.ACTOR.ID,
                SPEED: r.ACTOR.SPEED,
            });
        }
    }

    return entries;
}

/// =========================
/// Demo data
/// =========================

// Unit information
UNITS = [
    { ID: 0, TEAM: "ALLY", NAME: "Kasen",  CT: 0, SPEED: 2, BASE_SPEED: 4, EFFECTS: [] },
    { ID: 1, TEAM: "ALLY", NAME: "Marisa", CT: 30, SPEED: 15, BASE_SPEED: 15, EFFECTS: [] },
    { ID: 2, TEAM: "ENEMY", NAME: "Kedama",CT: 50, SPEED: 12, BASE_SPEED: 12, EFFECTS: [] },
];

// Scheduler (BUFF_ID required)
SCHEDULER = [];
STATE = state_init_for_units(UNITS);



// 例: グローバルで1手後に味方全体ヘイスト開始（BUFF_ID=100）
/*
array_push(SCHEDULER, {
    SCOPE: "GLOBAL",
    REMAINING: 1,
    TYPE: "BUFF_START",
    BUFF_ID: 100,
    PAYLOAD: { EFFECT: "TEAM_HASTE", TEAM: "ALLY", MULT: 1.5 }
});

// 例: 味方が3回行動したら解除（同じBUFF_ID=100）
array_push(SCHEDULER, {
    SCOPE: "ALLY",
    REMAINING: 3,
    TYPE: "BUFF_END",
    BUFF_ID: 100,
    PAYLOAD: { } // 解除は BUFF_ID で特定するので空でOK
});
*/


var entries = preview_turn_entries(UNITS, SCHEDULER, STATE, 20, !true);
ENTRIES = entries;
show_debug_message(ENTRIES);

with (obj_turn_ui_controller) {
	update_cards(entries);
}
	
count = 0;