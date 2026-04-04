/// @param { Struct.IsoMapCell } _isoMapCell
function BoardCell(_gridX, _gridY, _isoMapCell) constructor {
	occupantInstanceId = noone;
	gridX = _gridX;
	gridY = _gridY;
	gridH = _isoMapCell.height;
	tileId = _isoMapCell.tileId;
	spriteId = _isoMapCell.spriteId;
	
	// Refernce to the source object
	isoMapCell = _isoMapCell;
}


/// @param { Struct.IsoMap } _isoMap
function BoardRuntime(_isoMap) constructor {
	width = _isoMap.width;
	height = _isoMap.height;
	
	/// @type { Array<Array<Struct.BoardCell>> }
	cells = array_create(width);
	for (var i=0; i<width; i++) {
		cells[i] = array_create(height);
		for (var j=0; j<height; j++) {
			var _isoMapCell = _isoMap.data[i][j];
			cells[i][j] = new BoardCell(i, j, _isoMapCell);
		}
	}
	
	units_pos_by_id = {};
	
	analysis = new BoardAnalysis(self);
	
	is_inside = function(_i, _j) {
		return (_i >= 0) && (_i < width) && (_j >= 0) && (_j < height);
	}
	
	get_cell = function(_i, _j) {
		if (!is_inside(_i, _j)) return undefined;
		else return cells[_i][_j];
	}

	get_cell_height = function(_i, _j) {
		var cell = get_cell(_i, _j);
		if (is_undefined(cell)) return undefined;
		else return cell.gridH;
	}
	
	get_unit_at = function(_i, _j, team=noone) {
		if (!is_inside(_i, _j)) return noone;
		else {
			var instId = cells[_i][_j].occupantInstanceId;
			if (instId == noone) return noone;
			
			var unit = global.BattleRuntime.units.get(instId);
			if (team == noone || team == unit.team) {
				return instId;
			}
			return noone;
		}
	}
	
	is_occupied = function(_i, _j) {
		return get_unit_at(_i, _j) != noone;
	}
	
	get_unit_pos = function(_instanceId) {
		var index = string(_instanceId);
		if (variable_struct_exists(units_pos_by_id, index)) {
			return units_pos_by_id[$ index];
		}
		return undefined;
	}
	
	place_unit = function(_instanceId, _i, _j) {
		if (!is_inside(_i, _j)) return false;
		if (is_occupied(_i, _j)) return false;
		
		cells[_i][_j].occupantInstanceId = _instanceId;
		units_pos_by_id[$ _instanceId] = { gridX: _i, gridY: _j };
		return true;
	}
	
	remove_unit = function(_instanceId) {
		var unit = global.BattleRuntime.units.get(_instanceId);
		cells[unit.gridX][unit.gridY].occupantInstanceId = noone;
	}
	
	build_tile_instances = function() {
	    for (var i = 0; i < width; i++) {
	        for (var j = 0; j < height; j++) {
	            var p = iso_to_screen(i, j);
	            var cell = cells[i][j];

	            var gx = i;
	            var gy = j;
	            var h = cell.gridH;
	            var spr_idx = cell.spriteId;

	            var inst = instance_create_depth(p.x, p.y, 0, oMapChip);

	            with (inst) {
	                var spr = {
	                    index: spr_idx,
	                    height: h,
	                };
	                array_push(sprites, spr);

	                grid_x = gx;
	                grid_y = gy;
	                height = h;
	                threats = [];
	            }
	        }
	    }
	}
	
	build_unit_instance = function(_unitRuntime, _instanceType) {
		var u = _unitRuntime;
		var p = iso_to_screen(u.gridX, u.gridY);
		var s = string("icon_{0}", u.unitId);
		var s2 = string("icon_{0}2", u.unitId);
		var inst = instance_create_depth(p.x, p.y, 0, oUnit);
		inst.grid_x = u.gridX;
		inst.grid_y = u.gridY;
		inst.grid_h = cells[u.gridX][u.gridY].gridH;
		inst.sprite_index = global.ImageMasterDB.get(s).spriteId;
		inst.sprite_front = global.ImageMasterDB.get(s).spriteId;
		inst.sprite_back = global.ImageMasterDB.get(s2).spriteId;
		inst.instance_type = _instanceType;
		inst.parentUnit = u;
		
		u.artId = inst;
		u.gridH = inst.grid_h;
		
		place_unit(u.instanceId, u.gridX, u.gridY);
	}
}