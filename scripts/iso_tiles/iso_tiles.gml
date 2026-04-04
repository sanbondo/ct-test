function find_reachable_tiles(start_x, start_y, move_points, instance_type) {

    var pq = ds_priority_create(); // for cost-ordered expansion
    var visited = ds_map_create();       // "x,y" → minimum cost to reach
    var reachable = [];                 // return array

    var start_key = string(start_x) + "," + string(start_y);

    ds_priority_add(pq, start_key, 0);
    visited[? start_key] = 0;

    while (!ds_priority_empty(pq)) {

        // Get the tile with the lowest accumulated cost
        var current_key = ds_priority_delete_min(pq);
        var cost_here = visited[? current_key];
		
		// Decode tile coords
        var parts = string_split(current_key, ",");
        var cx = real(parts[0]);
        var cy = real(parts[1]);

        // Ignore tiles above total mobility (cannot move into them)
        if (cost_here > move_points) continue;
		if (array_length(oIso.GridData[cx][cy].occupied_by) > 0) {
			if (oIso.GridData[cx][cy].occupied_by[0].instance_type != instance_type) {
				continue;
			}
		}

        // Add to reachable list
        array_push(reachable, current_key);

        // 4-direction movement (change to 8 if needed)
        var dirs = [ [1,0], [-1,0], [0,1], [0,-1] ];

        for (var i = 0; i < array_length(dirs); i++) {
            var nx = cx + dirs[i][0];
            var ny = cy + dirs[i][1];

            // Check boundaries
			if (tile_check_out_of_boundary(nx, ny)) {
				continue;
			}

            var neighbor_key = string(nx) + "," + string(ny);
            var tile_move_cost = tile_get_cost(cx, cy, nx, ny);

            var new_cost = cost_here + tile_move_cost;

            // Skip if too expensive
            if (new_cost > move_points) continue;

            // If visiting first time or cheaper cost than before, update
            if (!ds_map_exists(visited, neighbor_key) || new_cost < visited[? neighbor_key]) {
                visited[? neighbor_key] = new_cost;
                ds_priority_add(pq, neighbor_key, new_cost);
            }
        }
    }

    // CLEANUP
    ds_priority_destroy(pq);
    ds_map_destroy(visited);
	
	// Parse result
	var reachable_parsed = [];
	
    for (var i = 0; i < array_length(reachable); i++) {
        var k = reachable[i];
        var parts = string_split(k, ",");

        var x1 = real(parts[0]);
        var y1 = real(parts[1]);

        array_push(reachable_parsed, [x1, y1]);
    }
	
	// Remove occupied tiles
	for (var i=array_length(reachable_parsed)-1; i>=0; i--) {
		var x1 = reachable_parsed[i][0];
		var y1 = reachable_parsed[i][1];
		if (array_length(oIso.GridData[x1][y1].occupied_by) > 0) {
			array_delete(reachable_parsed, i, 1);
		}
	}

    return reachable_parsed;  // array of "x,y" reachable tiles
}


function tile_check_out_of_boundary (nx, ny) {
	return (nx < 0 || nx > oIso._MapW - 1 || ny < 0 || ny > oIso._MapH - 1);
}


function tile_get_cost (cx, cy, nx, ny) {
	var ch = oIso.GridData[cx][cy].height;
	var nh = oIso.GridData[nx][ny].height;
	if (nh > ch + 1 || nh < ch - 1) {
		return 100;
	}
	else {
		return 1;
	}
}


function find_shortest_path(start_x, start_y, goal_x, goal_y, instance_type) {

    // Priority structure
    var pq = ds_priority_create();            // node → cost
    var visited = ds_map_create();            // "x,y" → cost
    var came_from = ds_map_create();          // "x,y" → "px,py"

    function _key(_x, _y) {
        return string(_x) + "," + string(_y);
    }

    var start_key = _key(start_x, start_y);
    var goal_key  = _key(goal_x,  goal_y);

    ds_priority_add(pq, start_key, 0);
    visited[? start_key] = 0;

    while (!ds_priority_empty(pq)) {

        // Remove the lowest-cost node
        var current_key = ds_priority_delete_min(pq);
        var cost_here = visited[? current_key];
		
		// Decode "x,y"
        var parts = string_split(current_key, ",");
        var cx = real(parts[0]);
        var cy = real(parts[1]);

        if (current_key == goal_key) break;

        var dirs = [ [1,0], [-1,0], [0,1], [0,-1] ];

        for (var i = 0; i < array_length(dirs); i++) {

            var nx = cx + dirs[i][0];
            var ny = cy + dirs[i][1];

            if (tile_check_out_of_boundary(nx, ny)) continue;
			
			if (array_length(oIso.GridData[nx][ny].occupied_by) > 0) {
				if (oIso.GridData[nx][ny].occupied_by[0].instance_type != instance_type) {
					continue;
				}
			}


            var neighbor_key = _key(nx, ny);
            var move_cost = tile_get_cost(cx, cy, nx, ny);
            var new_cost = cost_here + move_cost;

            // Unvisited or cheaper path?
            if (!ds_map_exists(visited, neighbor_key) || new_cost < visited[? neighbor_key]) {
                visited[? neighbor_key] = new_cost;
                came_from[? neighbor_key] = current_key;
                ds_priority_add(pq, neighbor_key, new_cost);
            }
        }
    }

    // ----------------------------------------------------
    // RECONSTRUCT PATH
    // ----------------------------------------------------
    var path = [];

    if (!ds_map_exists(came_from, goal_key)) {
        // No valid path
        ds_priority_destroy(pq);
        ds_map_destroy(visited);
        ds_map_destroy(came_from);
        return [[start_x, start_y]];
    }

    var current = goal_key;

    while (current != start_key) {

        var parts = string_split(current, ",");
        var x1 = real(parts[0]);
        var y1 = real(parts[1]);
        array_push(path, [x1, y1]);

        current = came_from[? current];

        if (!is_string(current)) break;
    }

    array_push(path, [start_x, start_y]);
    path = array_reverse(path);

    // Cleanup
    ds_priority_destroy(pq);
    ds_map_destroy(visited);
    ds_map_destroy(came_from);

    return path;
}


function highlight_tiles_by_array (ID, array, color, alpha, override="") {
	var color_data = { "color": color, "alpha": alpha };
	struct_replace_value(oIso.GridHighlight, ID, color_data);
	
	for (var i=0; i<array_length(array); i++) {
		var grid_x = array[i][0];
		var grid_y = array[i][1];
		var colors = oIso.GridData[grid_x][grid_y].colors;
		
		if (override != "") {
			var idx_to_override = struct_array_get_index(colors, "ID", override);
			if (idx_to_override != -1) {
				var color_obj = colors[idx_to_override];
				color_obj.show = false;
				color_obj.overriden_by = ID;
			}
		}
		
		var idx = struct_array_get_index(colors, "ID", ID);
		var color_obj = { "ID": ID, "show": true, "overriden_by": "" };
		if (idx == -1) {
			array_push(colors, color_obj);
		}
		else {
			delete colors[idx];
			colors[idx] = color_obj;
		}
	}
}


function find_highlight_tile (ID, grid_x, grid_y) {
	for (var i=0; i<array_length(oIso.GridData); i++) {
		for (var j=0; j<array_length(oIso.GridData[i]); j++) {
			if (i == grid_x && j == grid_y) {
				var map_chip = oIso.GridData[grid_x][grid_y];
				var colors = map_chip.colors;
				if (struct_array_get_index(colors, "ID", ID) != -1) {
					return map_chip;
				}
			}
		}
	}
	return noone;
}


function unhighlight_tiles_by_id (ID) {
	struct_remove_value(oIso.GridHighlight, ID);
	
	for (var i=0; i<array_length(oIso.GridData); i++) {
		for (var j=0; j<array_length(oIso.GridData[i]); j++) {
			var grid_x = i;
			var grid_y = j;
			var colors = oIso.GridData[grid_x][grid_y].colors;
			struct_array_remove(colors, "ID", ID);
		}
	}
}


function unhighlight_tiles_by_array (ID, array) {
	for (var i=0; i<array_length(array); i++) {
		var grid_x = array[i][0];
		var grid_y = array[i][1];
		var colors = oIso.GridData[grid_x][grid_y].colors;
		struct_array_remove(colors, "ID", ID);
		
		var idx = struct_array_get_index(colors, "overriden_by", ID);
		if (idx != -1) {
			colors[idx].show = true;
			colors[idx].overriden_by = "";
		}
	}
}


function occupy_tile (grid_x, grid_y, instance) {
	var array = oIso.GridData[grid_x][grid_y].occupied_by;
	if (array_get_index(array, instance.id) == -1) {
		array_push(array, instance.id);
	}
}


function unoccupy_tile (grid_x, grid_y, instance) {
	var array = oIso.GridData[grid_x][grid_y].occupied_by;
	array_remove(array, instance.id);
}


function tile_find_unit (grid_x, grid_y, instance_type) {
	var occupied_by = oIso.GridData[oCursor.grid_x][oCursor.grid_y].occupied_by;
	
	for (var i=0; i<array_length(occupied_by); i++) {
		if (occupied_by[i].instance_type == instance_type) {
			return occupied_by[i];
		}
	}
	
	return noone;
}


function tile_create_unit (grid_x, grid_y) {
	var b = global.BattleRuntime.board;
	
	var p = iso_to_screen(grid_x, grid_y);
	var inst = instance_create_depth(p.x, p.y, 0, oUnit);
	inst.grid_x = grid_x;
	inst.grid_y = grid_y;
	inst.grid_h = b.cells[grid_x][grid_y].gridH;
	
	//b.place_unit(
	//occupy_tile(grid_x, grid_y, inst);
		
	return inst;
}


function tile_create_player (UnitID, grid_x, grid_y) {
	var inst = tile_create_unit(grid_x, grid_y);
	with (inst) {
		sprite_index = global.ImageDB.get(string("icon_{0}", UnitID));
		instance_type = e__InstanceType.Player;
		
		sprite_front = global.ImageDB.get(string("icon_{0}", UnitID));
		sprite_back = global.ImageDB.get(string("icon_{0}2", UnitID));
		
		UNIT_ID = UnitID;
	}
	
	return inst;
}


function tile_create_enemy (UnitID, grid_x, grid_y) {
	var inst = tile_create_unit(grid_x, grid_y);
	with (inst) {
		sprite_index = global.ImageDB.get(string("icon_{0}", UnitID));
		instance_type = e__InstanceType.Enemy;
		
		sprite_front = global.ImageDB.get(string("icon_{0}", UnitID));
		sprite_back = global.ImageDB.get(string("icon_{0}2", UnitID));
		
		weapons = [
			{
				rMin: 2,
				rMax: 4,
				P: true,
			},
			{
				rMin: 1,
				rMax: 5,
				P: false,
			}
		];
		move_points = 4;
		AI = {
			base: {
				move: false,
				attackPriority: e__AttackPriority.closer,
				target: noone,
				target_via_move: false,
			},
		};
	}
	return inst;
}


