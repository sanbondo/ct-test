function ThreatEntry(_enemyId, _viaMove, _moveX, _moveY) constructor {
    enemyId   = _enemyId;  // id or index to your enemy list
    viaMove   = _viaMove;  // false = no move needed, true = needs to move first
    moveX     = _moveX;    // where the enemy would stand to attack
    moveY     = _moveY;
}


function threats_init () {
	for (var i=0; i<oIso._MapW; i++) {
		for (var j=0; j<oIso._MapH; j++) {
			struct_destroy(oIso.GridData[i][j].threats);
			oIso.GridData[i][j].threats = [];
		}
	}
}


function threats_add_attack_ring(enemy, originX, originY, rangeMin, rangeMax, viaMove) {
	var w = oIso._MapW;
	var h = oIso._MapH;
	
    for (var dx = -rangeMax; dx <= rangeMax; dx++) {
        for (var dy = -rangeMax; dy <= rangeMax; dy++) {
            var dist = abs(dx) + abs(dy); // or custom distance
            if (dist < rangeMin || dist > rangeMax) continue;
            var tx = originX + dx;
            var ty = originY + dy;

            if (tx < 0 || ty < 0 || tx >= w || ty >= h) continue;

            // TODO: line-of-sight / obstacles check if needed

            var cellList = oIso.GridData[tx][ty].threats;
            var entry    = enemy.id;
			if (array_get_index(cellList, entry) == -1) {
	            array_push(cellList, entry);
			}
        }
    }
}

function threats_get_range (enemy, viaMove) {
	var rMin = 100;
	var rMax = 0;
	for (var i=0; i<array_length(enemy.weapons); i++) {
		if (viaMove && enemy.weapons[i].P) {
			rMin = min(rMin, enemy.weapons[i].rMin);
			rMax = max(rMax, enemy.weapons[i].rMax);
		}
		else if (!viaMove) {
			rMin = min(rMin, enemy.weapons[i].rMin);
			rMax = max(rMax, enemy.weapons[i].rMax);
		}
	}
	return [rMin, rMax];
			
}


function threats_remove (enemy) {
	for (var i=0; i<oIso._MapW; i++) {
		for (var j=0; j<oIso._MapH; j++) {
			array_remove(oIso.GridData[i][j].threats, enemy.id);
		}
	}
}


function threats_build (enemy) {
	threats_remove(enemy);
	
	// 0) Get ranges
	var ranges = threats_get_range(enemy, false);
	
    // 1) No-move attack range
    threats_add_attack_ring(enemy, enemy.grid_x, enemy.grid_y, ranges[0], ranges[1], false);

    // 2) Move + attack
	if (enemy.AI.base.move) {
	    var tiles = find_reachable_tiles(enemy.grid_x, enemy.grid_y, enemy.move_points, e__InstanceType.Enemy);
		var ranges = threats_get_range(enemy, true);

	    for (var i = 0; i < array_length(tiles); i++) {
			var grid_x = tiles[i][0];
			var grid_y = tiles[i][1];
	        threats_add_attack_ring(enemy, grid_x, grid_y, ranges[0], ranges[1], true);
	    }
	}
}


function threats_build_all () {
	with (all) {
		if (object_index == oUnit && instance_type == e__InstanceType.Enemy){
			threats_build(self);
		}
	}
}


function threats_find_by_array (array) {
	var output = [];
	for (var i=0; i<array_length(array); i++) {
		var cx = array[i][0];
		var cy = array[i][1];
		if (array_length(oIso.GridData[cx][cy].threats) > 0) {
			array_push(output, [cx, cy]);
		}
	}
	return output;
}


function threats_update (grid_x, grid_y, player) {
	var threats = oIso.GridData[grid_x][grid_y].threats;
	for (var i=0; i<array_length(threats); i++) {
		var enemy = threats[i];
		
	}
}