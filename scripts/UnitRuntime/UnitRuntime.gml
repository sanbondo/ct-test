function UnitStats() constructor {
	hpMax = 1000;
	mpMax = 100;
	atk = 0;
	def = 0;
	hit = 0;
	eva = 0;
	agi = 10;
	mov = 4;
	
	skills = [];
	abilities = [];
	
	// helpers
	get_keys = function() {
		return variable_struct_get_names(self);
	}
	
	// update based on level, skills, etc.
	update = function(_level, _skills, _equipments) {
		hpMax += _level * 20;
		mpMax += _level * 2;
		atk += _level * 2;
		def += _level * 2;
		hit += _level * 2;
		eva += _level * 2;
		agi += _level * 2;
		
		// update skills
		array_copy(skills, 0, _skills, 0, array_length(_skills));

		// update abilities
	}
	
	copy_from_stats = function(_unitStats) {
		var keys = get_keys();
		for (var i=0; i<array_length(keys); i+=1) {
			var key = keys[i];
			var value = _unitStats[$ key];
			variable_struct_set(self, key, value);
		}
	}
	
	copy_from_master = function(_master) {
		hpMax = _master.hpMax;
		mpMax = _master.mpMax;
		atk = _master.atk;
		def = _master.def;
		hit = _master.hit;
		eva = _master.eva;
		agi = _master.agi;
		mov = _master.mov;
		abilities = _master.abilities;
	}
	
	build = function(_unitId, _level, _skills, _equipments) {
		/// @type { Struct.UnitMasterDB }
		var masterDB = global.UnitMasterDB;

		/// @type { Struct.UnitData }
		var master = masterDB.get(_unitId);
		
		copy_from_master(master);
		update(_level, _skills, _equipments);
	}
}


function UnitRuntimeBase(_team, _unitId) constructor {
	team = _team;
	
	// Logical position
	gridX = 0;
	gridY = 0;
	gridH = 0;
	
	// Basic stats
	baseStats = new UnitStats();
	currentStats = new UnitStats();
	
	level = 0;
	equipments = [];
	skills = [];
	
	// Runtime stats
	hpCurrent = 0;
	mpCurrent = 0;
	
	CT = 0;
	SPEED = 0;
	BASE_SPEED = 0;
	
	/// @type {array<BattleEffect>}
	effects = [];
	
	// Unique ID
	instanceId = 0;
	
	// Associated unit ID
	unitId = _unitId;
	
	// Link to sprite
	artId = undefined;
	
	// Dirty state flag
	isDirty = false;

	// Action state
	isActed = false;
	isMoved = false;

	reset = function() {
		isActed = false;
		isMoved = false;
	}
	
	mark_dirty = function() {
		isDirty = true;
	}
	
	build_base_stats = function() {
		baseStats.build(unitId, level, skills, equipments);
	}
	
	build_current_stats = function() {
		currentStats.copy_from_stats(baseStats);
		
		// apply equipments, skills
	};
	
	_super_build = function(_gridX, _gridY, _level, _equipments, _skills) {
		gridX = _gridX;
		gridY = _gridY;
		gridH = undefined; // require recomputation
		
		level = _level;
		equipments = _equipments;
		skills = _skills;
		
		build_base_stats();
		build_current_stats();
		
		hpCurrent = currentStats.hpMax;
		mpCurrent = currentStats.mpMax;

		CT = 0;
		BASE_SPEED = currentStats.agi;
	}
}


function PlayerRuntime(_unitId) : UnitRuntimeBase("PLAYER", _unitId) constructor {
	// override build logic
	build = function(_placement, _unitSave) {
		_super_build(
			_placement.gridX,
			_placement.gridY,
			_unitSave.level,
			_unitSave.skills,
			_unitSave.equipments
		);
	}
}


#macro AI_ATTACK_LOW_HP "LOW_HP"
#macro AI_ATTACK_HIGH_HIT "HIGH_HIT"
#macro AI_ATTACK_NEAREST "NEAREST"
#macro AI_ATTACK_FARTHEST "FARTHEST"
#macro AI_MOVE_APPROACH "APPROACH"
#macro AI_MOVE_ESCAPE "ESCAPE"

function EnemyAI() constructor {
	attackPriority = AI_ATTACK_NEAREST;
	movePriority = AI_MOVE_APPROACH;
}


function EnemyRuntime(_unitId) : UnitRuntimeBase("ENEMY", _unitId) constructor {
	// Enemy-specific runtime
	/// @type { Struct.EnemyAI | undefined }
	ai = undefined;
	targetInstanceId = undefined;
	targetReason = "";
	
	// override build logic
	build = function(_placement) {
		_super_build(
			_placement.gridX,
			_placement.gridY,
			_placement.level,
			[], // no additional skills
			_placement.equipments
		);
		ai = _placement.ai;
	}
	
	is_within_reach = function(_gridX, _gridY) {
		var key = string("{0}:{1}", _gridX, _gridY);
		var board = global.BattleRuntime.board;
		var threatCache = board.analysis.threatMap.threatCache;

		/// @type { Struct.ThreatRuntime }
		var threatRuntime = threatCache.get_by_actor_id(instanceId);
		var attackCells1 = threatRuntime.immediateAttackCells;
		var attackCells2 = threatRuntime.moveAttackCells;
		return variable_struct_exists(attackCells1, key) || variable_struct_exists(attackCells2, key);
	}
	
	_get_candidate_position = function(_targetId, _candidateX, _candidateY, _candidateInstanceId) {
		/// @type { Struct.PlayerRuntime | Struct.EnemyRuntime | noone }
		var target = global.BattleRuntime.units.get(_targetId);
		if (target == noone) return { x: 0, y: 0 };

		if (_targetId == _candidateInstanceId) {
			return { x: _candidateX, y: _candidateY };
		}
		return { x: target.gridX, y: target.gridY };
	};

	_get_distance = function(_targetId, _candidateX, _candidateY, _candidateInstanceId) {
		var pos = _get_candidate_position(_targetId, _candidateX, _candidateY, _candidateInstanceId);
		return abs(pos.x - gridX) + abs(pos.y - gridY);
	};

	_make_nearest_choice = function(_currentId, _nextId, _candidateX, _candidateY, _candidateInstanceId) {
		var cur_dist = _get_distance(_currentId, _candidateX, _candidateY, _candidateInstanceId);
		var next_dist = _get_distance(_nextId, _candidateX, _candidateY, _candidateInstanceId);

		if (next_dist < cur_dist) return { id: _nextId, reason: "Nearer" };
		if (next_dist == cur_dist && _nextId < _currentId) return { id: _nextId, reason: "Tie: smaller ID" };
		return { id: _currentId, reason: "Keep current" };
	};

	_select_best_by_priority = function(_candidateIds, _candidateX, _candidateY, _candidateInstanceId) {
		var units = global.BattleRuntime.units;
		var bestId = noone;
		var bestReason = "";

		for (var i = 0; i < array_length(_candidateIds); i++) {
			var candidateId = _candidateIds[i];
			var candidate = units.get(candidateId);
			if (candidate == noone) continue;

			if (bestId == noone) {
				bestId = candidateId;
				bestReason = "Initial candidate";
				continue;
			}

			if (ai.attackPriority == AI_ATTACK_NEAREST) {
				var choice = _make_nearest_choice(bestId, candidateId, _candidateX, _candidateY, _candidateInstanceId);
				if (choice.id != bestId) {
					bestId = choice.id;
					bestReason = choice.reason;
				}
			} else if (ai.attackPriority == AI_ATTACK_FARTHEST) {
				var cur_dist = _get_distance(bestId, _candidateX, _candidateY, _candidateInstanceId);
				var next_dist = _get_distance(candidateId, _candidateX, _candidateY, _candidateInstanceId);
				if (next_dist > cur_dist || (next_dist == cur_dist && candidateId < bestId)) {
					bestId = candidateId;
					bestReason = "Farthest (with tie by id)";
				}
			} else if (ai.attackPriority == AI_ATTACK_LOW_HP) {
				/// @type { Struct.PlayerRuntime }
				var bestUnit = global.BattleRuntime.units.get(bestId);

				/// @type { Struct.PlayerRuntime }
				var nextUnit = global.BattleRuntime.units.get(candidateId);
				if (bestUnit != noone && nextUnit != noone) {
					if (nextUnit.hpCurrent < bestUnit.hpCurrent || (nextUnit.hpCurrent == bestUnit.hpCurrent && candidateId < bestId)) {
						bestId = candidateId;
						bestReason = "Low HP (tie by id)";
					}
				}
			} else {
				// fallback to nearest if unknown priority
				var choice = _make_nearest_choice(bestId, candidateId, _candidateX, _candidateY, _candidateInstanceId);
				if (choice.id != bestId) {
					bestId = choice.id;
					bestReason = choice.reason;
				}
			}
		}

		return { id: bestId, reason: bestReason };
	};

	make_attack_decision = function(_candidateInstanceId, _candidateX, _candidateY, _include_self=true) {
		var board = global.BattleRuntime.board;

		if (is_undefined(ai)) {
			return { attack: false, reason: "No AI assigned" };
		}

		/// @type { Struct.ThreatRuntime }
		var threatRuntime = board.analysis.threatMap.threatCache.get_by_actor_id(instanceId);
		var candidateIds = array_unique(array_concat(threatRuntime.candidateInstanceIds, [_candidateInstanceId]));

		if (!_include_self) {
			var index = array_get_index(candidateIds, _candidateInstanceId);
			array_delete(candidateIds, index, 1);
		}

		var best = _select_best_by_priority(candidateIds, _candidateX, _candidateY, _candidateInstanceId);
		if (best.id == noone) {
			return { attack: false, reason: "No candidates", candidateId: noone };
		}

		if (best.id == _candidateInstanceId) {
			return { attack: true, reason: best.reason, candidateId: best.id };
		}

		return { attack: false, reason: "Better target exists", candidateId: best.id };
	};

	_distance_point = function(_x1, _y1, _x2, _y2) {
		return abs(_x1 - _x2) + abs(_y1 - _y2);
	};

	make_move_decision = function() {
		/// @type { Struct.BoardRuntime }
		var board = global.BattleRuntime.board;

		/// @type { Struct.MoveMap }
		var moveMap = board.analysis.moveMap;
		moveMap.compute(self);
        var candidateCells = moveMap.to_coord_array();

		if (is_undefined(ai)) {
			return { gridX: gridX, gridY: gridY, reason: "No AI assigned" };
		}

		// Determine move goal origin (target candidate position)
		var targetX = gridX;
		var targetY = gridY;
		if (!is_undefined(targetInstanceId) && targetInstanceId != noone) {
			var targetUnit = global.BattleRuntime.units.get(targetInstanceId);
			if (targetUnit != noone) {
				targetX = targetUnit.gridX;
				targetY = targetUnit.gridY;
			}
		} else {
			// No preselected target: pick a logical focal point based on move AI.
			var players = global.BattleRuntime.units.get_by_team("PLAYER", true);
			if (array_length(players) == 0) {
				// fallback to map center if no players
				if (!is_undefined(board) && !is_undefined(board.width) && !is_undefined(board.height)) {
					targetX = floor(board.width / 2);
					targetY = floor(board.height / 2);
				}
			} else {
				// choose the closest player as focal point for approach/escape behavior
				var bestPlayer = players[0];
				var bestDist = abs(bestPlayer.gridX - gridX) + abs(bestPlayer.gridY - gridY);
				for (var i = 1; i < array_length(players); i++) {
					var p = players[i];
					var d = abs(p.gridX - gridX) + abs(p.gridY - gridY);
					if (d < bestDist || (d == bestDist && p.instanceId < bestPlayer.instanceId)) {
						bestPlayer = p;
						bestDist = d;
					}
				}

				if (ai.movePriority == AI_MOVE_APPROACH || ai.movePriority == AI_MOVE_ESCAPE) {
					// use nearest player as the focal point
					targetX = bestPlayer.gridX;
					targetY = bestPlayer.gridY;
				} else {
					// fallback: use center of mass of players
					var sumX = 0;
					var sumY = 0;
					for (var i2 = 0; i2 < array_length(players); i2++) {
						sumX += players[i2].gridX;
						sumY += players[i2].gridY;
					}
					targetX = floor(sumX / array_length(players));
					targetY = floor(sumY / array_length(players));
				}
			}
		}

		var bestCell = { gridX: gridX, gridY: gridY };
		var bestReason = "Initial position";

		if (ai.movePriority == AI_MOVE_APPROACH) {
			var bestDist = _distance_point(gridX, gridY, targetX, targetY);
			for (var i = 0; i < array_length(candidateCells); i++) {
				var cell = candidateCells[i];
				var dist = _distance_point(cell[0], cell[1], targetX, targetY);
				if (dist < bestDist || (dist == bestDist && (cell[0] < bestCell.gridX || (cell[0] == bestCell.gridX && cell[1] < bestCell.gridY)))) {
					bestCell = { gridX: cell[0], gridY: cell[1] };
					bestReason = "Approach target";
					bestDist = dist;
				}
			}
		}
		else if (ai.movePriority == AI_MOVE_ESCAPE) {
			var bestDist = _distance_point(gridX, gridY, targetX, targetY);
			for (var i = 0; i < array_length(candidateCells); i++) {
				var cell = candidateCells[i];
				var dist = _distance_point(cell[0], cell[1], targetX, targetY);
				if (dist > bestDist || (dist == bestDist && (cell[0] < bestCell.gridX || (cell[0] == bestCell.gridX && cell[1] < bestCell.gridY)))) {
					bestCell = { gridX: cell[0], gridY: cell[1] };
					bestReason = "Escape target";
					bestDist = dist;
				}
			}
		} else {
			// fallback to stand still for unsupported priority
			return { gridX: gridX, gridY: gridY, reason: string("Move AI {0} not supported", ai.movePriority) };
		}

		return { gridX: bestCell.gridX, gridY: bestCell.gridY, reason: bestReason };
	}

	find_target = function() {
		/// @type { Struct.BoardRuntime }
		var board = global.BattleRuntime.board;

		/// @type { Struct.ThreatRuntime }
		var threatRuntime = board.analysis.threatMap.threatCache.get_by_actor_id(instanceId);
		if (array_length(threatRuntime.candidateInstanceIds) == 0) {
			targetInstanceId = noone;
			return;
		}

		var decision = _select_best_by_priority(threatRuntime.candidateInstanceIds, gridX, gridY, instanceId);
		targetInstanceId = decision.id;
		targetReason = decision.reason;
	}
	
	update_target = function(_candidateInstanceId) {
		/// @type { Struct.PlayerRuntime | Struct.EnemyRuntime }
		var candidate = global.BattleRuntime.units.get(_candidateInstanceId);
		
		// Check if the candidate is within the attack reach
		if (!is_within_reach(candidate.gridX, candidate.gridY)) {
			show_debug_message("-- Target out of reach");
			return false;
		}
		
		var decision = make_attack_decision(_candidateInstanceId);
		if (decision.attack) {
			show_debug_message("-- Target updated to {0} (reason: {1})", candidate.unitId, decision.reason);
			targetInstanceId = _candidateInstanceId;
			return true;
		}
		return false;
	}
}


function UnitRuntimeCache() : RuntimeCacheBase() constructor {
	data_by_team = {
		PLAYER: {},
		ENEMY: {},
	};
	
	actionCount = {};

	/// @type {array<PlayerRuntime | EnemyRuntime>}
	data_list = [];
	
	add_unit = function(_runtime) {
		actionCount[$ instanceId] = 0;
		_runtime.instanceId = instanceId;
		
		add(_runtime);
		array_push(data_list, _runtime);
	}
	
	add_player = function(_placement) {
		var unitId = _placement.unitId;
		var runtime = new PlayerRuntime(unitId);
		var save = global.UnitSaveDB.get(unitId);
		runtime.build(_placement, save);
		
		data_by_team.PLAYER[$ instanceId] = runtime;
		
		add_unit(runtime);
	};

	add_players = function(_playerPlacements) {
		for (var i=0; i<array_length(_playerPlacements); i++) {
			add_player(_playerPlacements[i]);
		}
	};
	
	add_enemy = function(_placement) {
		var unitId = _placement.unitId;
		var runtime = new EnemyRuntime(unitId);
		runtime.build(_placement);
		
		data_by_team.ENEMY[$ instanceId] = runtime;
		
		add_unit(runtime);
	}
	
	add_enemies = function(_enemyPlacements) {
		for (var i=0; i<array_length(_enemyPlacements); i++) {
			add_enemy(_enemyPlacements[i]);
		}
	}
	
	/// Copy only useful part
	get_CT_data = function() {
		var keys = get_keys();
		var out = [];
		for (var i=0; i<array_length(keys); i++) {
			var key = keys[i];
			var unit = data[$ key];
			
			array_push(out, {
				"instanceId": unit.instanceId,
				"CT": unit.CT,
				"BASE_SPEED": unit.BASE_SPEED,
				"team": unit.team,
			});
		}
		
		return out;
	}

	/// @template Array<Struct.PlayerRuntime | Struct.EnemyRuntime> 
	/// @param {string} _team
	/// @param {boolean} as_list - If true, returns an array of runtimes
	/// @return { Array<Struct.PlayerRuntime | Struct.EnemyRuntime> }
	get_by_team = function(_team, as_list=false) {
		var data = data_by_team[$ _team];
		if (as_list) {
			var out = [];
			var keys = variable_struct_get_names(data);
			for (var i=0; i<array_length(keys); i++) {
				array_push(out, data[$ keys[i]]);
			}
			return out;
		}
		return data;
	}
}