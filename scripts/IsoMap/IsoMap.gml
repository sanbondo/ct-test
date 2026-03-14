
function IsoMapCell() constructor {
	height = 0;
	tileId = noone;
	spriteId = noone;
}


function IsoMap() constructor {
	width = 0;
	height = 0;
	
	/// @type { Array<Struct.IsoMapCell }
	data = [];
	
	load_from_file = function(_filename) {
		var fileData = json_load(_filename);
		var _MapW = fileData.mapWidth;
		var _MapH = fileData.mapHeight;
		show_debug_message("load_map: reading {0}", _filename);
		show_debug_message("-- Map Width : {0}", _MapW);
		show_debug_message("-- Map Height: {0}", _MapH);
		
		var tiles = [tile00, tile01, tile02, tile03];
	
		// transpose
		var new_map = [];
		var rows = array_length(fileData.map);
		var cols = array_length(fileData.map[0]);

		for (var i = 0; i < cols; i++) {
		    var row = [];
		    for (var j = 0; j < rows; j++) {
				var item = variable_clone(fileData.map[j][i]);
				item.spriteId = tiles[item.tileId];
				
		        array_push(row, item);
		    }
		    array_push(new_map, row);
		}
		
		width = _MapW;
		height = _MapH;
		data = new_map;
	}
}