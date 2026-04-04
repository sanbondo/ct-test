function Threat() constructor {
	attackableEnemyInstanceIds = [];
	
	targetedInstanceId = noone;
	threatened = false;
	threatened_for_other = false;
	threateningEnemyInstanceIds = [];
	threateningReasons = [];
	threateningOtherEnemyInstanceIds = [];
	threateningOtherReasons = [];
	threateningOtherCandidateIds = [];

	add_to_list = function(_instanceId, _list) {
		if (array_get_index(_list, _instanceId) == -1) {
			array_push(_list, _instanceId);
		}
	}
	
	remove_from_list = function(_instanceId, _list) {
		var index = array_get_index(_list, _instanceId);
		if (index != -1) {
			array_delete(_list, index, 1);
		}
	}
	
	add_attackable_enemy = function(_instanceId) {
		add_to_list(_instanceId, attackableEnemyInstanceIds);
	}
	
	remove_attackable_enemy = function(_instanceId) {
		remove_from_list(_instanceId, attackableEnemyInstanceIds);
	}
	
	add_threat = function(_instanceId, _reason="") {
		threatened = true;
		add_to_list(_instanceId, threateningEnemyInstanceIds);
		add_to_list(_reason, threateningReasons);
	}

	add_threat_for_other = function(_instanceId, _reason, _candidateId) {
		threatened_for_other = true;
		array_push(threateningOtherEnemyInstanceIds, _instanceId);
		array_push(threateningOtherReasons, _reason);
		array_push(threateningOtherCandidateIds, _candidateId);
	}
	
	remove_threat = function(_instanceId) {
		var index = array_get_index(threateningEnemyInstanceIds, _instanceId);
		if (index != -1) {
			array_delete(threateningEnemyInstanceIds, index, 1);
			array_delete(threateningReasons, index, 1);
		}
	}
	
	clear_threat = function() {
		threatened = false;
		threatened_for_other = false;
		threateningEnemyInstanceIds = [];
		threateningReasons = [];
		attackableEnemyInstanceIds = [];
		threateningOtherEnemyInstanceIds = [];
		threateningOtherReasons = [];
		threateningOtherCandidateIds = [];
	}
}


function ThreatMap(_board) : BoardMapBase(_board, Threat) constructor {
	board = _board;
	debug = false;
	
	// Cache of per-enemy threat data
	threatCache = new ThreatRuntimeCache(board);
	
	// Build threatMap
	build = function(_ignoreInstanceId) {
		show_debug_message("ThreatMap.build: building theatCache for all enemies...");
		clear();
		threatCache.build_for_all_enemies(_ignoreInstanceId);
		import_from_threat_cache();
		
		for (var i=0; i<board.width; i++){
			var str = "";
			for (var j=0; j<board.height; j++) {
				str += string(array_length(data[i][j].attackableEnemyInstanceIds) > 0) + " ";
			}
			show_debug_message(str);
		}
		
		var units = global.BattleRuntime.units;
		var keys = units.get_keys();
		for (var i=0; i<array_length(keys); i++) {
			var key = keys[i];
			var unit = units.get(key);
			if (unit.team == "PLAYER") {
				show_debug_message("CHECKING IF {0} can be targeted", unit.unitId);
				
				var threat = board.analysis.threatMap.data[unit.gridX][unit.gridY];
				if (array_length(threat.attackableEnemyInstanceIds) == 0) {
					show_debug_message("-- No one can target here");
				}
				else {
					var enemyIds = threat.attackableEnemyInstanceIds;
					show_debug_message("-- {0} enemies can target here", array_length(enemyIds));
					show_debug_message("---- Threat: {0} (reason: {1})", threat.threatened, threat.threateningReasons);
				}
			}
		}
	}
	
	clear_enemy_data = function(_instanceId) {
		var threatRuntime = threatCache.get_by_actor_id(_instanceId);		
		var cellsList = [threatRuntime.immediateAttackCells, threatRuntime.moveAttackCells];
		for (var i=0; i<array_length(cellsList); i++) {
			var cells = cellsList[i];
			var keys = variable_struct_get_names(cells);
			for (var j=0; j<array_length(keys); j++) {
				var key = keys[j];
				var pos = cells[$ key];
				if (board.is_inside(pos.gridX, pos.gridY)) {
					data[pos.gridX][pos.gridY].remove_attackable_enemy(_instanceId);
				}
			}
		}
	}
	
	clear = function() {
		for (var i=0; i<board.width; i++) {
			for (var j=0; j<board.height; j++) {
				data[i][j].clear_threat();
			}
		}
	}
	
	
	compute = function(_actor, _ignoreInstanceId) {
		// Ensure threat cache is built with optional ignored unit (the unit currently moving)
		threatCache.build_for_all_enemies(_ignoreInstanceId);

		var _actorMoveMap = board.analysis.moveMap;
		var grids = _actorMoveMap.to_coord_array();

		var allAttackableEnemyInstanceIds = [];
		for (var i=0; i<array_length(grids); i++) {
			var destX = grids[i][0];
			var destY = grids[i][1];

			/// @type { Struct.Threat }
			var threat = data[destX][destY];
			
			// Look for all attackable enemies from this position
			var enemyIds = threat.attackableEnemyInstanceIds;
			for (var j=0; j<array_length(enemyIds); j++) {
				var enemyId = enemyIds[j];
				if (array_get_index(allAttackableEnemyInstanceIds, enemyId) == -1) {
					array_push(allAttackableEnemyInstanceIds, enemyId);
				}
			}
		}

		for (var i=0; i<array_length(grids); i++) {
			var destX = grids[i][0];
			var destY = grids[i][1];

			/// @type { Struct.Threat }
			var threat = data[destX][destY];
			
			// Look for all attackable enemies
			//var enemyIds = threat.attackableEnemyInstanceIds;
			var enemyIds = allAttackableEnemyInstanceIds;
			if (debug) show_debug_message("threatMap.compute: # of attackable enemies: {0} at ({1}, {2})", array_length(enemyIds), destX, destY);
			for (var j=0; j<array_length(enemyIds); j++) {
				var enemyId = enemyIds[j];

				/// @type {Struct.EnemyRuntime}
				var enemy = global.BattleRuntime.units.get(enemyId);
				if (debug) show_debug_message("# Enemy {0}: {1} (id {2})", j, enemy.unitId, enemyId);
				
				var includeSelf = (array_get_index(threat.attackableEnemyInstanceIds, enemyId) != -1);

				// check if a given enemy wants to target the actor
				var targetDecision = enemy.make_attack_decision(_actor.instanceId, destX, destY, includeSelf);
				if (targetDecision.attack) {
					threat.add_threat(enemyId, targetDecision.reason);
				} else if (targetDecision.candidateId != noone) {
					threat.add_threat_for_other(enemyId, targetDecision.reason, targetDecision.candidateId);
				}
			}
		}
	}
	
	
	add_enemy_data = function(_instanceId) {
		var threatRuntime = threatCache.get_by_actor_id(_instanceId);
		var cellsList = [threatRuntime.immediateAttackCells, threatRuntime.moveAttackCells];
		for (var i=0; i<array_length(cellsList); i++) {
			var cells = cellsList[i];
			var keys = variable_struct_get_names(cells);
			for (var j=0; j<array_length(keys); j++) {
				var key = keys[j];
				var pos = cells[$ key];
				if (board.is_inside(pos.gridX, pos.gridY)) {
					data[pos.gridX][pos.gridY].add_attackable_enemy(_instanceId);
					if (debug) show_debug_message("-- # of attackable enemies from ({1}, {2}): {0}", array_length(data[pos.gridX][pos.gridY].attackableEnemyInstanceIds), pos.gridX, pos.gridY);
				}
			}
		}
	}
	
	
	import_from_threat_cache = function() {
		var keys = threatCache.get_keys();
		for (var i=0; i<array_length(keys); i++) {
			var key = keys[i];
			var runtime = threatCache.get(key);
			var instanceId = runtime.enemyInstanceId;
			add_enemy_data(instanceId);
		}
	}
}


function ThreatRuntime(_instanceId, _board, _ignoreInstanceId) constructor {
	enemyInstanceId = _instanceId;
	board = _board;
	actor = global.BattleRuntime.units.get(enemyInstanceId);
	dirty = true;
	originX = noone;
	originY = noone;
 	
 	// optional: instance id to ignore when building attack candidates
 	ignoredInstanceId = _ignoreInstanceId;

	rmin = 1;
	rmax = 3;
	
	moveMap = new MoveMap(board);
	immediateAttackCells = {};
	moveAttackCells = {};
	candidateInstanceIds = [];
	
	clear = function() {
		candidateInstanceIds = [];
		immediateAttackCells = {};
		moveAttackCells = {};
		dirty = true;
	}
	
	add_to_list = function(_instanceId, _list) {
		if (array_get_index(_list, _instanceId) == -1) {
			array_push(_list, _instanceId);
		}
	}
	
	get_attackable_from_pos = function(_cells, _gridX, _gridY) {
		for (var i=-rmax; i<=rmax; i++) {
			for (var j=-rmax; j<=rmax; j++) {
				var dist = abs(i) + abs(j);
				if (dist >= rmin && dist <= rmax) {
					
					var key = string("{0}:{1}", _gridX + i, _gridY + j);
					if (!variable_struct_exists(_cells, key)) {
						_cells[$ key] = { gridX: _gridX + i, gridY: _gridY + j };
						
						var targetInstanceId = board.get_unit_at(_gridX + i, _gridY + j, "PLAYER");
						if (targetInstanceId != noone && !is_undefined(targetInstanceId)) {
							// If this position is occupied by the unit we're currently moving, skip adding it
							if (is_undefined(ignoredInstanceId) || targetInstanceId != ignoredInstanceId) {
								add_to_list(targetInstanceId, candidateInstanceIds);
								if (array_get_index(candidateInstanceIds, targetInstanceId) == -1) {
									show_debug_message("Found player at ({0}, {1}): adding to candidates", _gridX + i, _gridY + j);
								}
							}
						}
					}
				}
			}
		}
	}
	
	/*
	get_candidates = function() {
		var keys = array_concat(variable_struct_get_names(immediateAttackCells), variable_struct_get_names(moveAttackCells));
		var out = [];
		for (var i=0; i<array_length(keys); i++) {
			var xy = string_split(keys[i], ":");
			var x1 = real(xy[0]);
			var y1 = real(xy[1]);
			var unit = board.get_unit_at(x1, y1) ;
			if (unit != noone && array_get_index(out, unit.instanceId) == -1) {
				array_push(out, unit.instanceId);
			}
		}
		return out;
	}
	*/
	
	build_immediate_attack = function() {
		get_attackable_from_pos(immediateAttackCells, actor.gridX, actor.gridY);
	}
	
	build_move_then_attack = function() {
		for (var i=0; i<moveMap.board.width; i++) {
			for (var j=0; j<moveMap.board.height; j++) {
				if (moveMap.data[i][j].reachable) {
					get_attackable_from_pos(moveAttackCells, i, j);
				}
			}
		}
	}
	
	build = function(_ignoreInstanceId) {
		clear();
		
		// Update origin
		originX = actor.gridX;
		originY = actor.gridY;
		
		// Set range from actor's first ability
		if (array_length(actor.currentStats.abilities) > 0) {
			var abilityId = actor.currentStats.abilities[0];
			var ability = global.AbilityMasterDB.get(abilityId);
			rmin = ability.targeting.rangeMin;
			rmax = ability.targeting.rangeMax;
		}
		
		// Move map
		moveMap.compute(actor, _ignoreInstanceId);
		
		// Immediate attack
		build_immediate_attack();
		
		// Move then attack
		build_move_then_attack();
		
		// show_debug_message("ThreatRuntime.build: immediateAttackCells {0}", immediateAttackCells);
		// show_debug_message("ThreatRuntime.build: moveAttackCells {0}", moveAttackCells);
		// show_debug_message("ThreatRuntime.build: candidateInstanceIds {0}", candidateInstanceIds);
		
		dirty = false;
	}
}


function ThreatRuntimeCache(_board) : RuntimeCacheBase() constructor {
	board = _board;
	id_by_actor_id = {};
	
	find_by_actor_id = function(_actorId) {
		if (variable_struct_exists(id_by_actor_id, _actorId)) {
			return id_by_actor_id[$ _actorId];
		}
		return noone;
	}
	
	get_by_actor_id = function(_actorId) {
		var index = find_by_actor_id(_actorId);
		if (index != noone) {
			return get(index);
		}
		return noone;
	}
	
	build_for_all_enemies = function(_ignoreInstanceId) {
		var units = global.BattleRuntime.units;
		var keys = units.get_keys();
		var enemies = units.get_by_team("ENEMY", true);
		for (var i=0; i<array_length(enemies); i++) {
			var unit = enemies[i];
			if (unit.team == "ENEMY") {
				show_debug_message("build_for_all_enemies: Creating new ThreatRuntime for {0} (instanceId {1})", unit.unitId, unit.instanceId);
				var runtime = new ThreatRuntime(unit.instanceId, board, _ignoreInstanceId);
				runtime.build(_ignoreInstanceId);
				
				// show_debug_message("-- new runtime id: {0}", instanceId);
				id_by_actor_id[$ unit.instanceId] = instanceId;
				
				add(runtime);
			}
		}
	}
	
	build_for_enemy = function(_enemyInstanceId, _ignoreInstanceId) {
		var runtime = get_by_actor_id(_enemyInstanceId);
		if (runtime != noone) {
			// update the ignored id for this runtime if provided
			if (!is_undefined(_ignoreInstanceId)) runtime.ignoredInstanceId = _ignoreInstanceId;
			runtime.build(_ignoreInstanceId);
		}
	}
}
