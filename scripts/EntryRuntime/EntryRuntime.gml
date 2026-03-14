#macro ENTRY_TYPE_UNIT "UNIT"
#macro ENTRY_TYPE_EVENT "EVENT"


function EntryRuntime(_entryKey, _entryType, _payload) constructor {
	key = _entryKey;
	entryType = _entryType;
	payload = _payload;
	
	toString = function() {
		return string("{key: {0} type: {1}}", key, entryType);
	}
}


function EventSimulator() constructor {
	var cache = global.BattleRuntime;
	unitsCache = cache.units.get_CT_data();
	eventsCache = variable_clone(cache.events);
	effectsCache = variable_clone(cache.effects);
	actionCountCache = variable_clone(cache.units.actionCount);
	
	/// @desription Handle TIE Break
	pick_actor_from = function(_candidates) {
		var best = _candidates[0];

	    for (var i = 1; i < array_length(_candidates); i++) {
	        var u = _candidates[i];

	        if (u.CT > best.CT) best = u;
	        else if (u.CT == best.CT) {
	            var spd_u = get_effective_speed(u);
	            var spd_b = get_effective_speed(best);

	            if (spd_u > spd_b) best = u;
	            else if (spd_u == spd_b) {
	                if (u.instanceId < best.instanceId) best = u;
	            }
	        }
		}

	    return best;
	}
	
	fire_due_events = function(_dueEvents, debug=false) {
		for (var i=0; i<array_length(_dueEvents); i++) {
			var event = _dueEvents[i];
			eventsCache.fire(event, effectsCache, debug);
		}
	}
	
	get_effective_speed = function(_unitCT) {
		var _speed = _unitCT.BASE_SPEED;
		var mult = 1;
		var add = 0;
		
		// ACTIVE_BUFFS を走査して乗算
		var keys = effectsCache.get_keys();
		for (var i=0; i<array_length(keys); i++) {
			var key = keys[i];
			var effect = effectsCache.get(key);
			
			if (string_pos("HASTE", effect.effectId) > 0) {
				if (effectsCache.is_targeted(effect, _unitCT)) {
					var effObj = global.EffectDB.get(effect.effectId);
					var entry = effObj.effectGroups.entries[0];
					var val = entry.payload.value;
					
		            add += val;
		        }
			}
	    }

		_speed += add;
		_speed *= mult;
		_speed = max(1, _speed);

		return _speed;
	}
	
	tick_one = function(simulate=true, debug=false) {
	    var eps = power(10, -6);

	    // 1) ready
	    var ready = [];
	    for (var i = 0; i < array_length(unitsCache); i++) {
	        var unit = unitsCache[i];
	        if (unit.CT >= 100 - eps) array_push(ready, unit);
	    }

	    if (array_length(ready) == 0) {
	        // 2) compute best_t using effective speed
	        var best_t = power(10, 10);

	        for (var i = 0; i < array_length(unitsCache); i++) {
	            var unit = unitsCache[i];
	            var spd = get_effective_speed(unit);
	            var t = (100 - unit.CT) / spd;
	            if (t < best_t) best_t = t;
	        }

	        // 3) advance CT
	        for (var i = 0; i < array_length(unitsCache); i++) {
	            var u2 = unitsCache[i];
	            var spd2 = get_effective_speed(u2);
	            u2.CT += spd2 * best_t;
	        }

	        // 4) ready again
	        ready = [];
	        for (var i = 0; i < array_length(unitsCache); i++) {
				var unit = unitsCache[i];
	            if (unit.CT >= 100 - eps) array_push(ready, unit);
	        }
	    }

	    // 5) pick actor + consume CT
	    var actor = pick_actor_from(ready);

	    // デバッグ用：この瞬間の有効速度を actor.SPEED に入れておく（preview表示用）
	    var actorSpeed = get_effective_speed(actor);

		// actor決定直後（actor.SPEEDを入れる直前でも後でもOK）
		var uid = actor.instanceId;

		// 次の行動番号（1-based）
		var a = variable_struct_get(actionCountCache, string(uid));
		
		var next_n = a + 1;
		
		// この行動の安定キー
		var action_key = string("{0}:{1}", uid, next_n);

		// 実戦カウンタを進める
		actionCountCache[$ uid] = next_n;

	    actor.CT -= 100;

	    // 6) scheduler tick -> due -> apply
		eventsCache.tick(actor);

		// Pop due events and udpate cache
	    var dueEvents = eventsCache.pop_due();

		// Update effects
		fire_due_events(dueEvents, debug);
		
		if (!simulate) {
			global.BattleRuntime.events = variable_clone(eventsCache);
			global.BattleRuntime.effects = variable_clone(effectsCache);
			global.BattleRuntime.units.actionCount = variable_clone(actionCountCache);
			
			var units = global.BattleRuntime.units;
			for (var i=0; i<array_length(unitsCache); i++) {
				var cache = unitsCache[i];
				var inst = cache.instanceId;

				var unit = units.get(inst);
				unit.CT = cache.CT;
			}
		}

	    // popped.DUE を作った直後にイベントカード化（★ここ）
		//var event_entries = make_event_entries_from_due(popped.DUE, _state);

		// 既存のバフ適用など（今まで通り）
		//apply_due_events(_units, _state, popped.DUE, debug);
		
		

		return {
			actorInstanceId: uid,
			actionKey: action_key,
			eventEntries: [],
			currentSpeed: actorSpeed,
			
		};
	}
	
	get_preview_entries = function(_N, _debug) {
		var entries = [];
		var nIter = 0;
		var maxIter = 100;
		
		while (array_length(entries) < _N && nIter < maxIter) {
			nIter += 1;
			
			var result = tick_one(_debug);
			
			// Insert event cards
			if (array_length(result.eventEntries) > 0) {
			}
			
			if (array_length(entries) < _N) {
				var instanceId = result.actorInstanceId;
				var unit = global.BattleRuntime.units.get(instanceId);
				
				var entry = new EntryRuntime(
					result.actionKey,
					ENTRY_TYPE_UNIT,
					{ "instanceId": result.actorInstanceId, "actor": unit }
				);
				
				array_push(entries, entry);
			}
		}
		
		return entries;
	}
}

