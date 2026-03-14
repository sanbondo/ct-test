function PlayerSetup (_players = []) constructor {
	/// @type { Array<PlayerSetupData> }
	units = _players;
	
	_push = function (_playerSetup) {
		array_push(units, _playerSetup);
	}
}


function PlayerSetupData (_unit_id, _ix, _iy) constructor {
	unitId = _unit_id;
	gridX = _ix;
	gridY = _iy;
}


function EnemySetup (_enemies = []) constructor {
	units = _enemies;
}


function EnemySetupData (_unit_id, _ix, _iy, _level) constructor {
	unitId = _unit_id;
	gridX = _ix;
	gridY = _iy;
	level = _level;
}