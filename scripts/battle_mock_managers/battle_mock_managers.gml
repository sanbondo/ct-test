/// scr_battle_mock_managers.gml

function TurnManagerMock() constructor {
    idx = 0;

	get_next_entry = function(ctx) {
		var entries = [];
		
		with (_ObjCT) {
			var simulator = new EventSimulator();
			var result = simulator.tick_one(false);
			show_debug_message("--- TICK RESULT: {0}", result);
			
			entries = simulator.get_preview_entries(20);
			show_debug_message("--- NEXT ENTRIES:");
			show_debug_message(entries);
			show_debug_message("EVENTS:  {0}", global.BattleRuntime.events.data);
			show_debug_message("EFFECTS: {0}", global.BattleRuntime.effects.data);
			
			delete simulator;
		}
		
		with (obj_turn_ui_controller) {
		    //update_cards(entries);
			self.request_update(entries);
		}
		
		show_debug_message(entries);
		
		return entries[0];
	}
}

function EventRunnerMock() constructor {
    // event_id を受け取って開始した体で数フレーム動かす
    current_id = -1;
    left = 0;

    start = function(event_id, ctx) {
        current_id = event_id;
        left = 30; // 30フレームで終了
        LOG("EventRunner START id=" + string(event_id));
    };

    step = function(ctx) {
        left -= 1;
        if (left <= 0) {
            LOG("EventRunner DONE id=" + string(current_id));
            current_id = -1;
            return { done: true, result: "ok" };
        }
        return { done: false, result: "" };
    };
}