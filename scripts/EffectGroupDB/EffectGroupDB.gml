#macro STACK_POLICY_ADD "ADD"
#macro STACK_POLICY_MULT "MULT"
#macro STACK_POLICY_MAX "MAX"
#macro STACK_POLICY_MIN "MIN"
#macro STACK_POLICY_REPLACE "REPLACE"

function EffectGroup(_stackPolicy, _stackGroup, _payload, _toLabel, _onApply) constructor {
	effectGroupId = _effectGroupId;
	effectGroupType = "";
}


function EffectGroupEntries(_entries) constructor {
	entries = _entries;
	
	get_labels = function() {
		var labels = [];
		for (var i=0; i<array_length(entries); i++) {
			var group = entries[i];
			var groupId = group.effectGroupId;
			var payload = group.payload;
			var eGroup = global.EffectGroupDB.get(groupId);
			var label = eGroup.toLabel(payload);
			array_push(labels, label);
		}
		return labels;
	}
	
	get_text = function() {
		var labels = get_labels();
		return labels[0];
	}
}


function Effect(_effectId, _tickType, _duration, _effectGroups, _text) constructor {
	effectId = _effectId;
	tickType = _tickType;
	duration = _duration;
	effectGroups = new EffectGroupEntries(_effectGroups);
	text = _text;
	
	get_text = function() {
		if (is_undefined(text)) {
			return effectGroups.get_text();
		}
		else return text;
	}
}


function EffectGroupDB(_source) : DataDBBase("EffectGroup", _source) constructor {
	load_mock = function() {
		data = {
			HASTE_ADD: {
				stackPolicy: STACK_POLICY_ADD,
				stackGroup: "AGI",
				params: ["param", "value"],
				toLabel: function(_payload) { return string("AGI +{0}", _payload.value) },
			},
			HASTE_MULT: {
				stackPolicy: STACK_POLICY_MULT,
				stackGroup: "AGI",
				params: ["param", "value"],
				toLabel: function(_payload) { return string("AGI +{0}%", _payload.value) },
			}
		}
	}
	
	if (!is_undefined(_source)) {
		load({ mode: _source });
	}
}


function EffectDB(_source) : DataDBBase("Effect", _source) constructor {
	load_mock = function() {
		add_records([
			new Effect(
				"HASTE_ADD_SELF", 
				TICK_TYPE_PLAYER,
				5,
				[{
					effectGroupId: "HASTE_ADD",
					payload: {
						value: 50,
					}
				}],
				undefined
			),
		], "effectId");
	}
	
	if (!is_undefined(_source)) {
		load({ mode: _source });
	}
}