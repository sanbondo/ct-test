/// scr_battle_mock_managers.gml

function TurnManagerMock() constructor {
    idx = 0;

    // 適当に player/enemy/event を回す
    get_next_entry_old = function(ctx) {
        idx += 1;

        // 3回に1回は event カード
        if (idx % 3 == 0) return { type: "event", event_id: 1000 + idx };

        // 交互に player / enemy
        if (idx % 2 == 1) return { type: "player", actor_id: 101 };
        return { type: "enemy", actor_id: 201 };
    };
	
	get_next_entry = function(ctx) {
		var entries = [];
		
		with (_ObjCT) {
			var result = step_one_with_scheduler(UNITS, SCHEDULER, STATE, true);
			var next_actor_name = result.ACTOR.NAME;
			SCHEDULER = result.SCHED;
			STATE = result.STATE;
			
			entries = preview_turn_entries(UNITS, SCHEDULER, STATE, 20, !true);
			ENTRIES = entries;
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