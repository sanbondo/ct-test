function UnitPlacementBase(_unitId, _ix, _iy) constructor {
	unitId = _unitId;
	gridX = _ix;
	gridY = _iy;
}


function PlayerPlacement(_unitId, _ix, _iy) : UnitPlacementBase(_unitId, _ix, _iy) constructor {
}

function EnemyPlacement(_unitId, _ix, _iy, _level, _equipments, _ai) : UnitPlacementBase(_unitId, _ix, _iy) constructor {
	level = _level;
	equipments = [];
	ai = _ai;
}