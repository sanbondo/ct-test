function RuntimeCacheBase() constructor {
	instanceId = 0;
	data = {};
	
	add = function(_runtime) {
		if (variable_struct_exists(data, instanceId)) {
			show_debug_message("ALREADY EXISTS!");
		}
		else {
			data[$ instanceId] = _runtime;
			_runtime.instanceId = instanceId;
		}
		
		instanceId += 1;
		
		return _runtime.instanceId;
	}
	
	remove_by_id = function(_instanceId) {
		if (!variable_struct_exists(data, _instanceId)) {
			show_debug_message("ERROR!");
		}
		else {
			variable_struct_remove(data, _instanceId);
		}
	}
	
	get_keys = function() {
		return variable_struct_get_names(data);
	}
	
	get = function(key) {
		if (variable_struct_exists(data, key)) {
			return data[$ key];
		}
		return noone;
	}
	
	struct_copy = function(_struct) {
		return json_parse(json_stringify(_struct));
	}

	copy_data = function() {
		return struct_copy(data);
	}
}