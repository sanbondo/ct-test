#macro TICK_TYPE_ALWAYS "ALWAYS" 
#macro TICK_TYPE_PLAYER "PLAYER"
#macro TICK_TYPE_ENEMY "ENEMY"
#macro TICK_TYPE_UNIT "UNIT"

#macro EVENT_TYPE_DEFAULT "DEFAULT"
#macro EVENT_TYPE_BUFF_START "BUFF_START"
#macro EVENT_TYPE_BUFF_END "BUFF_END"
#macro EVENT_TYPE_SPELLCARD "SPELLCARD"


function EventRuntime() constructor {
	instanceId = noone;
	tickType = TICK_TYPE_ALWAYS;
	eventType = EVENT_TYPE_DEFAULT;
	remaining = 0;
	payload = undefined;
	
	toString = function() {
		return string(
			"{instanceId: {0} type: {1} tickType: {2} remaining {3}}", 
			instanceId, 
			eventType, 
			tickType, 
			remaining
		);
	}
}


function EventRuntimeCache() : RuntimeCacheBase() constructor {
	add_effect = function(_effectRuntime) {
		// Schedule BUFF_END
		var effect = global.EffectDB.get(_effectRuntime.effectId);
		var endEvent = new EventRuntime();
		endEvent.eventType = EVENT_TYPE_BUFF_END;
		endEvent.tickType = effect.tickType;
		endEvent.remaining = effect.duration;
		endEvent.payload = {
			instanceId: _effectRuntime.instanceId,
		};
		add(endEvent);
	}
	
	/// @param {Struct.PlayerRuntime | Struct.EnemyRuntime} _actorRuntime
	tick = function(_actorRuntime) {
		var keys = get_keys();
		
		for (var i=0; i<array_length(keys); i++) {
			var key = keys[i];
			var event = data[$ key];
			var is_tick = false;
			
			switch (event.tickType) {
				case TICK_TYPE_ALWAYS:
					is_tick = true;
					break;
					
				case TICK_TYPE_PLAYER:
					is_tick = (_actorRuntime.team == "PLAYER");
					break;
					
				case TICK_TYPE_ENEMY:
					is_tick = (_actorRuntime.team == "ENEMY");
					break;
					
				case TICK_TYPE_UNIT:
					if (!variable_struct_exists(event.payload, "instanceId")) {
						show_debug_message("ERROR: NO TICK TARGET!");
					}
					else {
						is_tick = (_actorRuntime.instanceId == event.payload.instanceId);
					}
					break;
			}
			
			if (is_tick) {
				event.remaining -= 1;
			}
		}
	}
	
	/// @param {Struct.EventRuntime} _eventRuntime
	/// @param {boolean} update_runtime
	/// @param {boolean} debug
	fire = function(_eventRuntime, _effectRuntimeCache, debug=false) {
		switch (_eventRuntime.eventType) {
			case EVENT_TYPE_BUFF_END:
				if (!variable_struct_exists(_eventRuntime.payload, "instanceId")) {
                    if (debug) show_debug_message("!! BUFF_START missing instanceId");
                    break;
                }

				_effectRuntimeCache.remove_by_id(_eventRuntime.payload.instanceId);
				break;
				
			case EVENT_TYPE_SPELLCARD:
				break;
		}
	}
	
	pop_due = function() {
		var due = [];
	    var kept = [];

		var keys = get_keys();
	    for (var i = 0; i < array_length(keys); i++) {
			var key = keys[i];
	        var event = data[$ key];
	        if (event.remaining <= 0) {
				array_push(due, event);
				remove_by_id(event.instanceId);
				show_debug_message("!!! popped {0}", event);
			}
	    }

	    return due;
	}
}
