
var simulator = new EventSimulator();
var entries = simulator.get_preview_entries(20);
show_debug_message(entries);

with (obj_turn_ui_controller) {
	update_cards(entries);
}
	
count = 0;
/*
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

/// Buff state (preview-only)
/// state は preview 用の「現在有効なバフ(active_buffs)」を保持
/// @param {array<Struct.PlayerRuntime | Struct.EnemyRuntime>} _units
function state_init_for_units(_units) {
    // UNIT_SEQ[unit_id] = そのユニットが何回行動したか（実戦の累積）
    // 次の行動に付けるKEYは (unit_id):(UNIT_SEQ[unit_id] + 1)
    var max_id = -1;
    for (var i = 0; i < array_length(_units); i++) {
        var unit = _units[i];
        max_id = max(max_id, unit.instanceId);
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


/// Preview order with scheduler + buffs
/// @param {array<Struct.PlayerRuntime | Struct.EnemyRuntime>} _units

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

// Unit information
/// @type {array<Struct.PlayerRuntime | Struct.EnemyRuntime>}
UNITS = global.BattleCache.units.data_list;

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