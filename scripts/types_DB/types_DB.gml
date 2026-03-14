


function UnitRuntime (_unit_id) constructor {
	UNIT_ID = _unit_id;
	LEVEL = 0;
	
	EFFECTS = [];
	EFFECTS_BY_ID = {};
	
	IS_DIRTY = false;
	BASE_STATS = stats_make_zero();
	UPDATED_STATS = stats_make_zero();
	
	HP_CURRENT = 0;
	MP_CURRENT = 0;
	
	CT = 0;
	SPEED = 0;
	
	// update status
	_build = function () {};
};