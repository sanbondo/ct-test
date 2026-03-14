#macro TARGET_TYPE_NONE "NONE"
#macro TARGET_TYPE_UNITS "UNITS"
#macro TARGET_TYPE_RANGE "RANGE"
#macro TARGET_TYPE_PLAYERS "PLAYERS"
#macro TARGET_TYPE_ENEMIES "ENEMIES"
#macro TARGET_TYPE_ALL "ALL"

function EffectRuntime(_effectId, _casterInstanceId) constructor {
	instanceId = noone;
	effectId = _effectId; // id for DB lookup
	targetType = TARGET_TYPE_NONE;
	remaining = 0;
	casterInstanceId = _casterInstanceId;
	targetInstanceIds = [];
	targetGridX = undefined;
	targetGridY = undefined;
	
	toString = function() {
		return string(
			"{ id: {0} effectId: {1} target: {2} remaining: {3} {4}}",
			instanceId,
			effectId,
			targetType,
			remaining,
			!is_undefined(casterInstanceId) ? string("casterId: {0}", casterInstanceId) : ""
		);
	}
};


function EffectRuntimeCache() : RuntimeCacheBase() constructor {
	is_targeted = function(_effectRuntime, _unitRuntime) {
		switch (_effectRuntime.targetType) {
			case TARGET_TYPE_ALL:
				return true;
				
			case TARGET_TYPE_PLAYERS:
				return (_unitRuntime.team == TEAM_PLAYER);
				
			case TARGET_TYPE_ENEMIES:
				return (_unitRuntime.team == TEAM_ENEMY);
				break;
				
			case TARGET_TYPE_UNITS:
				return (array_get_index(_effectRuntime.targetInstanceIds, _unitRuntime.instanceId) != -1);
		}
	}
};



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


/// @param {Struct.BattleEffect} _effectId
function get_effect_rule(_effectId) {
    if (is_undefined(global.EFFECT_RULES)) return undefined;
    if (!variable_struct_exists(global.EFFECT_RULES, _effectId)) return undefined;
    return global.EFFECT_RULES[$ _effectId];
}