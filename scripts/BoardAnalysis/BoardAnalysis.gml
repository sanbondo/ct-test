function BoardAnalysis(_board) constructor {
	board = _board;
	
	// Reachable tiles for a given unit
	moveMap = new MoveMap(board);
	
	// Attackable tiles by arbitrary enemies
	threatMap = new ThreatMap(board);
	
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
			threat: false
		};
		
		st.move = moveMap.data[_gridX][_gridY].reachable;
		st.threat = threatMap.data[_gridX][_gridY].threatened;
		
		return st;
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


