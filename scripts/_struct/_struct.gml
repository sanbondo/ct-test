function struct_destroy (struct) {
	var debug = !true;
	
	if (typeof(struct) == "array") {
		for (var i=0; i<array_length(struct); i++) {
			if (debug) {
				show_debug_message(struct[i]);
			}
			struct_destroy(struct[i]);
		}
		struct = -1;
	}
	else if (typeof(struct) == "struct") {
		var names = variable_struct_get_names(struct);
		for (var i=0; i<array_length(names); i++) {
			var name  = names[i];
			var value = variable_struct_get(struct, name);
			
			struct_destroy(value);
		}
		delete struct;
	}
}


function struct_replace_value (struct, ID, value) {
	if (variable_struct_exists(struct, ID)) {
		var value_old = variable_struct_get(struct, ID);
		struct_destroy(value_old);
	}
	variable_struct_set(struct, ID, value);
}


function struct_remove_value (struct, ID) {
	if (variable_struct_exists(struct, ID)) {
		var value_old = variable_struct_get(struct, ID);
		struct_destroy(value_old);
	
		variable_struct_remove(struct, ID);
	}
}


function struct_array_get_index (struct_array, key, value) {
	if (typeof(struct_array) == "array") {
		for (var i=0; i<array_length(struct_array); i++) {
			var struct = struct_array[i];
			if (variable_struct_exists(struct, key)) {
				if (variable_struct_get(struct, key) == value) {
					return i;
				}
			}
		}
	}
	return -1;
}


function struct_array_remove (struct_array, key, value) {
	var idx = struct_array_get_index(struct_array, key, value);
	if (idx != -1) {
		struct_destroy(struct_array[idx]);
		array_delete(struct_array, idx, 1);
	}
}