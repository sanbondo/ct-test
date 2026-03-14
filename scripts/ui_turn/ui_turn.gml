/// -------------------------------------------------------
/// Script: ui_turn__entries_to_ids(entries)
/// returns array of string ids ("12","13",...)
/// -------------------------------------------------------
function ui_turn__entries_to_ids(_entries) {
    var out = array_create(array_length(_entries));
    for (var i = 0; i < array_length(_entries); i++) {
        out[i] = string(_entries[i].key);
    }
    return out;
}

/// -------------------------------------------------------
/// Script: ui_turn__after_set(entries)
/// returns ds_map id -> true (must be destroyed by caller)
/// -------------------------------------------------------
function ui_turn__after_set(_entries) {
    var m = ds_map_create();
    for (var i = 0; i < array_length(_entries); i++) {
        ds_map_set(m, string(_entries[i].key), true);
    }
    return m;
}

/// -------------------------------------------------------
/// Script: ui_turn__map_keys_to_array(map)
/// -------------------------------------------------------
function ui_turn__map_keys_to_array(_map) {
    var out = [];

    var key = ds_map_find_first(_map);

    while (key != undefined)
    {
        array_push(out, key);
        key = ds_map_find_next(_map, key);
    }

    return out;
}