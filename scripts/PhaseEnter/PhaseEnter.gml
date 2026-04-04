// ---------------------------
// ENTER
// ---------------------------
function PhaseEnter() : PhaseBase("ENTER") constructor {
	_enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);
        base_layers = [
            new LayerDebugText("enter_text", "ENTER (boot) ...", 20, 20)
        ];
		
		global.ImageMasterDB = new ImageMasterDB("mock");
		global.UnitMasterDB = new UnitMasterDB("mock");
		global.UnitSaveDB = new UnitSaveDB("mock");
		global.EffectGroupDB = new EffectGroupDB("mock");
		global.EffectDB = new EffectDB("mock");
		global.AbilityMasterDB = new AbilityMasterDB("mock");
		global.AnimationMasterDB = new AnimationMasterDB("mock");
		
		var isoMap = new IsoMap();
		isoMap.load_from_file("iso_map4.json");
		
		var playerPlacements = [
			new PlayerPlacement("Kasen", 3, 2),
			new PlayerPlacement("Reimu", 5, 5)
		];
		
		var enemyPlacements = [
			new EnemyPlacement("Kedama", 8, 8, 5, [], { attackPriority: AI_ATTACK_NEAREST, movePriority: AI_MOVE_APPROACH }),
			new EnemyPlacement("Kedama", 4, 2, 5, [], { attackPriority: AI_ATTACK_LOW_HP, movePriority: AI_MOVE_APPROACH }),
		];
		
		global.BattleRuntime = {
			units: new UnitRuntimeCache(),
			events: new EventRuntimeCache(),
			effects: new EffectRuntimeCache(),
			board: new BoardRuntime(isoMap),
		};
		global.BattleRuntime.units.add_players(playerPlacements);
		global.BattleRuntime.units.add_enemies(enemyPlacements);
		
		global.BattleRuntime.board.build_tile_instances();
		global.BattleRuntime.board.analysis.threatMap.build();
		
		show_debug_message("-- SETUP COMPLETE --");
		show_debug_message(global.BattleRuntime.units.get_keys());
		show_debug_message(global.TargetingType);
	
		global.SessionData = new SessionData("Test01");

        // ちょっと待ってsetupへ
        push_action(ctrl, ctx, new ActionWait(20));
    };

    update = function(ctrl, ctx) {
        _super_update(ctrl, ctx);

        if (is_done) {
            result = "to_setup";
        }
    };
}