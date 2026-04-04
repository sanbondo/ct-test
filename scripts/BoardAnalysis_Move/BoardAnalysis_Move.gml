function MoveData() constructor {
	reachable = false;
	cost = 999999;
	remain = -1;
	prev = undefined;
}


function MoveMap(_board) : BoardMapBase(_board, MoveData) constructor {
	originX = undefined;
	originY = undefined;
    ignoreInstanceId = undefined;
	
	get_key = function(_x, _y) {
        return string(_x) + "," + string(_y);
    };

    parse_key = function(_key) {
        var parts = string_split(_key, ",");
        return {
            x: real(parts[0]),
            y: real(parts[1])
        };
    };
	
	get_cost = function(_unit, _cx, _cy, _nx, _ny) {
        var ch = board.cells[_cx][_cy].gridH;
        var nh = board.cells[_nx][_ny].gridH;

        if (nh > ch + 1 || nh < ch - 1) {
            return 100;
        } else {
            return 1;
        }
    };

    can_enter = function( _unit, _x, _y) {
        var cell = board.cells[_x][_y];
        var occ = cell.occupantInstanceId;
        if (occ != noone) {
            // If this occupant is the ignored instance, treat as empty
            if (!is_undefined(ignoreInstanceId) && occ == ignoreInstanceId) {
                // allow entry
                show_debug_message("can_enter: Ignoring occupant {0} at ({1},{2}) due to ignoreInstanceId!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!", occ, _x, _y);
            } else {
                var occUnit = global.BattleRuntime.units.get(occ);
                if (occUnit.team == _unit.team) {
                    return true;
                }
                else {
                    return false;
                }
            }
        }

        // check terrain, wall, etc.

        return true;
    };
	
    can_stop_on = function( _unit, _x, _y) {
        if (board.is_occupied(_x, _y)) {
            var occ = board.get_unit_at(_x, _y);
            if (!is_undefined(ignoreInstanceId) && occ == ignoreInstanceId) return true;
            return false;
        }

        return true;
    }
	
	/// @param {Struct.PlayerRuntime} _unit
    compute = function(_unit, _ignoreInstanceId) {
        reset();
		
        // set optional ignore id for this compute run
        ignoreInstanceId = _ignoreInstanceId;

		originX = _unit.gridX;
		originY = _unit.gridY;

        var origin_x = _unit.gridX;
        var origin_y = _unit.gridY;
        var move_points = _unit.currentStats.mov;
        var unit_id = _unit.unitId;

        var pq = ds_priority_create();
        var visited = ds_map_create();

        var start_key = get_key(origin_x, origin_y);
        ds_priority_add(pq, start_key, 0);
        visited[? start_key] = 0;

        data[origin_x][origin_y].reachable = true;
        data[origin_x][origin_y].cost = 0;
        data[origin_x][origin_y].remain = move_points;
        data[origin_x][origin_y].prev = undefined;

        while (!ds_priority_empty(pq)) {
            var current_key = ds_priority_delete_min(pq);
            var cost_here = visited[? current_key];
            if (cost_here > move_points) continue;

            var p = parse_key(current_key);
            var cx = p.x;
            var cy = p.y;

            // Check occupation
            if (board.is_occupied(cx, cy) && !(cx == origin_x && cy == origin_y)) {
                var occ = board.get_unit_at(cx, cy);
                // Assuming unit_id is the instance id, and if same, allow
                if (occ != unit_id && occ != ignoreInstanceId) continue;
            }

            data[cx][cy].reachable = true;
            data[cx][cy].cost = cost_here;
            data[cx][cy].remain = move_points - cost_here;

            var dirs = [[1,0],[-1,0],[0,1],[0,-1]];
            for (var i = 0; i < array_length(dirs); i++) {
                var nx = cx + dirs[i][0];
                var ny = cy + dirs[i][1];

                if (!board.is_inside(nx, ny)) continue;

                var step_cost = get_cost(_unit, cx, cy, nx, ny);
                var new_cost = cost_here + step_cost;

                if (new_cost > move_points) continue;
                if (!can_enter(_unit, nx, ny)) continue;

                var neighbor_key = get_key(nx, ny);

                if (!ds_map_exists(visited, neighbor_key) || new_cost < visited[? neighbor_key]) {
                    visited[? neighbor_key] = new_cost;
                    ds_priority_add(pq, neighbor_key, new_cost);

                    data[nx][ny].reachable = true;
                    data[nx][ny].cost = new_cost;
                    data[nx][ny].remain = move_points - new_cost;
                    data[nx][ny].prev = { x: cx, y: cy };
                }
            }
        }

        // usually remove occupied final destinations
        for (var i = 0; i < board.width; i++) {
            for (var j = 0; j < board.height; j++) {
                if (!data[i][j].reachable) continue;
                if (i == origin_x && j == origin_y) continue;
                if (!can_stop_on(_unit, i, j)) {
                    data[i][j].reachable = false;
                }
            }
        }

        ds_priority_destroy(pq);
        ds_map_destroy(visited);
    };
	
	build_path = function(_goal_x, _goal_y) {
	    var path = [];

	    if (_goal_x < 0 || _goal_x >= board.width || _goal_y < 0 || _goal_y >= board.height) {
	        return [[originX, originY]];
	    }

	    if (!data[_goal_x][_goal_y].reachable) {
	        return [[originX, originY]];
	    }

	    var current = get_key(_goal_x, _goal_y);

	    while (current != get_key(originX, originY)) {
	        var parts = string_split(current, ",");
	        var x1 = real(parts[0]);
	        var y1 = real(parts[1]);
	        array_push(path, [x1, y1]);

	        if (is_undefined(data[x1][y1].prev)) {
	            return [[originX, originY]];
	        }

	        var prev = data[x1][y1].prev;
	        current = get_key(prev.x, prev.y);
	    }

	    array_push(path, [originX, originY]);
	    return array_reverse(path);
	};
	
	to_coord_array = function() {
        var result = [];
        for (var x1 = 0; x1 < board.width; x1++) {
            for (var y1 = 0; y1 < board.height; y1++) {
                if (data[x1][y1].reachable) {
                    array_push(result, [x1, y1]);
                }
            }
        }
        return result;
    };
}

