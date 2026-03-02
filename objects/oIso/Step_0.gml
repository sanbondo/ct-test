

switch (step) {
	case e__Iso_Step.Idle:
		MapFilename = "iso_map4.json";
		step = e__Iso_Step.Init;
		break;
		
	case e__Iso_Step.Init:
		load_map(MapFilename);
		TileSprites = load_tile_sprites();
		
		create_tiles();
		create_cursor();
		threats_init();
		
		tile_create_player("Kasen", 4, 4);
		tile_create_player("Reimu", 5, 6);
		tile_create_enemy("Kedama", 8, 8);
		
		threats_build_all();
		
		step = e__Iso_Step.SelectPlayer;
		status = e__Iso_Status.SelectMap;
		oCursor.status = e__Cursor_Status.Active;
		break;
		
	case e__Iso_Step.SelectPlayer:
		if (status == e__Iso_Status.SelectMap) {
			if (gamepad_button_check_pressed(0, gp_face2)) {
				var inst = tile_find_unit(oCursor.grid_x, oCursor.grid_y, e__InstanceType.Player);
		
				if (inst != noone) {
					global.SelectedUnit = inst;
					inst.selected = true;
				
					var array = find_reachable_tiles(oCursor.grid_x, oCursor.grid_y, 5, e__InstanceType.Player);
					var threats = threats_find_by_array(array);
					highlight_tiles_by_array("MOVE", array, c_red, 0.5);
					highlight_tiles_by_array("THREATS", threats, c_purple, 0.5, "MOVE");
					unoccupy_tile(inst.grid_x, inst.grid_y, inst);
					threats_update(inst.grid_x, inst.grid_y, inst);
					
					oIso.status = e__Iso_Status.SelectMoveTarget;
				}
			}
		}
		else if (status == e__Iso_Status.SelectMoveTarget) {
			if (gamepad_button_check_pressed(0, gp_face2)) {
				if (find_highlight_tile("MOVE", oCursor.grid_x, oCursor.grid_y)) {
					MovePath = find_shortest_path(global.SelectedUnit.grid_x, global.SelectedUnit.grid_y, oCursor.grid_x, oCursor.grid_y, e__InstanceType.Player);
					global.SelectedUnit.selected = false;
				
					unhighlight_tiles_by_id("MOVE");
					unhighlight_tiles_by_id("THREATS");
			
					gp_di = MovePath[0][0];
					gp_dj = MovePath[0][1];
				
					oIso.status = e__Iso_Status.MoveUnit;
					oCursor.status = e__Cursor_Status.Inactive;
				}
			}
		}
		else if (status == e__Iso_Status.MoveUnit) {
			if (array_length(MovePath) > 0) {
				if (oIso.move_unit(global.SelectedUnit, gp_di, gp_dj, 5)) {
					array_delete(oIso.MovePath, 0, 1);
			
					if (array_length(MovePath) > 0) {
						gp_di = MovePath[0][0];
						gp_dj = MovePath[0][1];
					}
					else {
						occupy_tile(gp_di, gp_dj, global.SelectedUnit);
						global.SelectedUnit = noone;
						oIso.status = e__Iso_Status.SelectMap;
						oCursor.status = e__Cursor_Status.Active;
					}
				}
			}
		}
		break;
}