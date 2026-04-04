function BoardAnalysis(_board) constructor {
	board = _board;
	
	// Reachable tiles for a given unit
	moveMap = new MoveMap(board);
	
	// Attackable tiles by arbitrary enemies
	threatMap = new ThreatMap(board);

	targetMap = new GridMap(board);
	impactMap = new GridMap(board);
	
	danmakuMap = undefined;
	
	dirtyMove = true;
	dirtyAttack = true;
	dirtyThreat = true;
	dirtyDanmaku = true;
	
	mark_all_dirty = function() {
		dirtyMove = true;
		dirtyAttack = true;
		dirtyThreat = true;
		dirtyDanmaku = true;
	}
	
	clear_analysis = function() {
		moveMap = undefined;
		attackReachMap = undefined;
		threatMap = undefined;
		danmakuMap = undefined;
		
		mark_all_dirty();
	}
	
	get_tile_overlay_state = function(_gridX, _gridY) {
		var st = {
			zoc: false,
			move: false,
			threat: false,
			target: false,
			threatStrength: 0,
		};
		
		st.move = moveMap.data[_gridX][_gridY].reachable;
		st.threat = threatMap.data[_gridX][_gridY].threatened;
		st.target = targetMap.data[_gridX][_gridY].active;
		st.threatStrength = array_length(threatMap.data[_gridX][_gridY].threateningEnemyInstanceIds);
		
		return st;
	}

	get_cells_in_diamond = function(_gridX, _gridY, _gridH, _rangeMin, _rangeMax, _heightDiffLimit = 999) {
		var cells = [];
		
		for (var i=-_rangeMax; i<=_rangeMax; i++) {
			for (var j=-_rangeMax; j<=_rangeMax; j++) {
				var dist = abs(i) + abs(j);
				if (dist >= _rangeMin && dist <= _rangeMax) {
					var cellX = _gridX + i;
					var cellY = _gridY + j;
					if (board.is_inside(cellX, cellY)) {
						if (abs(board.cells[cellX][cellY].gridH - _gridH) <= _heightDiffLimit) {
							array_push(cells, { gridX: cellX, gridY: cellY });
						}
					}

					// Also check if cells are attackable (due to height differences, etc.)
				}
			}
		}
		
		return cells;
	}
}


function BoardMapBase(_board, _elementClass) constructor {
	board = _board;
	elementClass = _elementClass;
	data = [];
	
	reset = function() {
        for (var i = 0; i < board.width; i++) {
            data[i] = array_create(board.height);
            for (var j = 0; j < board.height; j++) {
                data[i][j] = new elementClass();
            }
        }
    };

    reset();
}


function GridData() constructor {
	active = false;
}


function GridMap(_board) : BoardMapBase(_board, GridData) constructor {
}