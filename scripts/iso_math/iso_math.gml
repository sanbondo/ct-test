

/// map_height(i, j) -> int
function map_height(i, j, W, H) {
    if (i < 0 || j < 0 || i >= W || j >= H) return 0;
    // 1D array layout: idx = i + j*W
	return global.Map.map[i][j].height;
}

/// spawn_unit(i, j, spr)
function spawn_unit(_i, _j, _spr) {
    var u = instance_create_layer(0, 0, "Instances", oUnit);
    u.i = _i; 
    u.j = _j;
    u.sprite_index = _spr; u.depth = -1000;

    var h = global.Map.map[_i][_j].height;
    var p = iso_to_screen_elev(_i, _j, h, TILE_H / 2);
    u.x = p.x; 
    u.y = p.y;
	u.grid_x = u.i;
	u.grid_y = u.j;

    occ_set(_i, _j, u);
    return u;
}

// Helpers
function occ_index(i, j) { return i + j * global.Map.mapWidth; }

function unit_at(i, j) {
    var idx = occ_index(i, j);
    return (idx >= 0 && idx < array_length(global.Occ)) ? global.Occ[idx] : noone;
}

function occ_set(i, j, inst) {
    global.Occ[ occ_index(i, j) ] = inst;
}



/// unit_move_to(unit, ti, tj)
function unit_move_to(_u, _ti, _tj) {
    // Clear old occupancy
    occ_set(_u.i, _u.j, noone);

    // Update grid coords
    _u.i = _ti; _u.j = _tj;

    // Set new occupancy
    occ_set(_ti, _tj, _u);

    // Compute elevated screen pos for target and set tween target
    var h  = map_height(_ti, _tj);
    var p  = iso_to_screen_elev(_ti, _tj, h);

    _u.tx = p.x; _u.ty = p.y;
}