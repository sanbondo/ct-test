// Occupancy grid: instance id or noone
global.Occ = array_create(global.Map.mapWidth * global.Map.mapHeight, noone);

// Selected unit (instance id or noone)
global.SelectedUnit = noone;



spawn_unit(2,2,icon_Kasen);
 
spawn_unit(2,3,icon_Kasen);

global.Unit = oCursor;