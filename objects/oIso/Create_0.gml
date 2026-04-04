sort = "none";

// Create camera
_camera = iso_camera_create();

// Local variables
_MapW = 0;
_MapH = 0;
_MapData = [];
MapFilename = "";

GridData = [];
GridWidth = 0;
GridHeight = 0;
GridHighlight = {};

// control variables
step = e__Iso_Step.Idle;
status = e__Iso_Status.Idle;

global.SelectedUnit = noone;

_MapW = global.BattleRuntime.board.width;
_MapH = global.BattleRuntime.board.height;
GridData = global.BattleRuntime.board.cells;

function load_map (filename) {
	var data = json_load(filename);
	
	_MapW = data.mapWidth;
	_MapH = data.mapHeight;
	show_debug_message("oIsoMap.load_map: reading {0}", filename);
	show_debug_message("-- Map Width : {0}", _MapW);
	show_debug_message("-- Map Height: {0}", _MapH);
	
	// transpose
	var new_map = [];
	var rows = array_length(data.map);
	var cols = array_length(data.map[0]);

	for (var i = 0; i < cols; i++) {
	    var row = [];
	    for (var j = 0; j < rows; j++) {
	        array_push(row, data.map[j][i]);
	    }
	    array_push(new_map, row);
	}
	MapData = new_map;
}


function load_tile_sprites () {
	return [tile00, tile01, tile02, tile03];
}

function create_tiles () {
	for (var i=0; i<_MapW; i++) {
		var row = [];
		for (var j=0; j<_MapH; j++) {
			var p = iso_to_screen(i, j);
			var inst = instance_create_depth(p.x, p.y, 0, oMapChip);
			var data = MapData[i][j];
			
			with (inst) {
				var spr = {
					index: oIso.TileSprites[data.tileId],
					height: data.height,
				};
				array_push(sprites, spr);
			
				grid_x = i;
				grid_y = j;
				height = data.height;
				threats = [];
			};
			array_push(row, inst);
			
			delete p;
		}
		array_push(GridData, row);
	}
}

function create_cursor () {
	var i = floor(_MapW / 2);
	var j = floor(_MapH / 2);
	var h = GridData[i][j].gridH;
	var p = iso_to_screen_elev(i, j, h);
	
	var inst = instance_create_depth(p.x, p.y, 0, oCursor);
	with (inst) {
		grid_x = i;
		grid_y = j - h * TILE_H / 2;
		grid_h = h;
	}
	iso_camera_set_position(_camera, p.x, p.y, h);
	
	delete p;
	
	return inst;
}

function move_unit (unit_id, dest_i, dest_j, step_size) {
	var dest_height = GridData[dest_i][dest_j].gridH;
	var dest_pos = iso_to_screen_elev(dest_i, dest_j, dest_height * (unit_id.object_index == oCursor));
	var distance = point_distance(unit_id.x, unit_id.y, dest_pos.x, dest_pos.y);
	var direct = point_direction(unit_id.x, unit_id.y, dest_pos.x, dest_pos.y);
	
	var grid_distance = point_distance(0, 0, TILE_W, TILE_H) / 2;
	
	if (unit_id.object_index == oUnit) {
		if (dest_i < unit_id.grid_x) {
			unit_id.image_xscale = 1;
			unit_id.sprite_index = unit_id.sprite_back;
		} else if (dest_i > unit_id.grid_x) {
			unit_id.image_xscale = -1;
			unit_id.sprite_index = unit_id.sprite_front;
		} else if (dest_j < unit_id.grid_y) {
			unit_id.sprite_index = unit_id.sprite_back;
			unit_id.image_xscale = -1;
		} else if (dest_j > unit_id.grid_y) {
			unit_id.sprite_index = unit_id.sprite_front;
			unit_id.image_xscale = 1;
		}
	}
	
	var dx = step_size * cos(degtorad(direct));
	var dy = -step_size * sin(degtorad(direct));
	var dh = 0;
	var done = false;
	
	if (step_size >= distance) {
		dx = dest_pos.x - unit_id.x;
		dy = dest_pos.y - unit_id.y;
		done = true;
	}
	unit_id.x += dx;
	unit_id.y += dy;
	
	if (step_size >= distance) {
		unit_id.grid_x = dest_i;
		unit_id.grid_y = dest_j;
		unit_id.grid_h = dest_height;
	}
	else {
		if (distance < grid_distance * 0.4) {
			dh = dest_height - unit_id.grid_h;
			unit_id.grid_h += dh;
		}
	}
	
	if (unit_id.object_index == oCursor) {
		iso_camera_follow_cursor(oIso._camera, unit_id.x, unit_id.y, dx, dy);
	}
	
	return done;
}