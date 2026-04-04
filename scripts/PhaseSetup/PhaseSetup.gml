// ---------------------------
// SETUP
// ---------------------------
function PhaseSetup() : PhaseBase("SETUP") constructor {
	_enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        base_layers = [
            new LayerDebugText("setup_text", "SETUP (mock loading) ...", 20, 20)
        ];

        // モックロード
        push_action(ctrl, ctx, new ActionWait(20));

        // Create core controller and UI controller instances (capture ids)
        var controller_inst = instance_create_depth(0, 0, 0, _ObjCT);
        var ui_controller_inst = instance_create_depth(0, 0, 0, obj_turn_ui_controller);

        // --- Load map data and attach to controller ---
		phase_setup_load_data(global.SessionData.stageID);

        // --- Create/initialize ISO view and give it the map reference ---
		phase_setup_init_view();
		
		var board = global.BattleRuntime.board;
		var units = global.BattleRuntime.units;
		var keys = units.get_keys();
		for (var i=0; i<array_length(keys); i++) {
			var key = keys[i];
			var unit = units.get(key);
			
			if (unit.team == "PLAYER") {
				board.build_unit_instance(unit, e__InstanceType.Player);
			}
			else {
				board.build_unit_instance(unit, e__InstanceType.Enemy);
			}
		}

		ctx.current_turn = TEAM_PLAYER;

        // 例：入場時イベントをoverlayで出す（任意）
        //push_overlay(ctrl, ctx, new OverlaySlideDialog("Stage Start", "This is a mock setup overlay."));
		//push_overlay(ctrl, ctx, new OverlayGlobalMenu());
		//
		//push_overlay(ctrl, ctx, new OverlayUnitMenu(500, 500, ["Attack", "Skill", "Wait"]));
		
		// Mock wait
		//push_action(ctrl, ctx, new ActionShowOverlaySlideDialog("Stage Start", "This is a mock setup overlay. Press to continue..."));
    };

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (is_done) {
            result = "to_run";
			
			/*
			var units = global.BattleRuntime.units;
			var keys = units.get_keys();
			for (var i=0; i<array_length(keys); i++) {
				var key = keys[i];
				var unit = units.get(key);
			
				if (unit.team == "PLAYER") {
					var inst = tile_create_player(
						unit.unitId,
						unit.gridX,
						unit.gridY,
					);
					unit.gridH = inst.grid_h;
				}
				else {
					var inst = tile_create_enemy(
						unit.unitId,
						unit.gridX,
						unit.gridY,
					);
					unit.gridH = inst.grid_h;
				}
			}
			*/
        }
    };
}


function phase_setup_load_data (_stageID) {
	var players = [
		new PlayerSetupData("Reimu", 4, 4),
		new PlayerSetupData("Kasen", 8, 2),
	];
	
	var enemies = [
		new EnemySetupData("Kedama", 8, 8, 5),
	];
	
	global.PlayerSetup = new PlayerSetup(players);
	global.EnemySetup = new EnemySetup(enemies);
	
	global.MapFilename = "iso_map4.json";
}


function phase_setup_init_view () {
	if (!instance_exists(oIso)) {
		instance_create_depth(0, 0, 0, oIso);
	}
}