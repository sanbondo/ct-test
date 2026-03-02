/// @description Insert description here
// You can write your code in this editor
exit;

if (keyboard_check_pressed(vk_enter)) {
	show_debug_message("Doing something...");
	show_debug_message("NEXT STEP!");
	
	var result = step_one_with_scheduler(UNITS, SCHEDULER, STATE, true);
	var next_actor_name = result.ACTOR.NAME;
	SCHEDULER = result.SCHED;
	STATE = result.STATE;
	
	if (count == 2) {
		/*
		// 例: 単体ヘイスト（UNIT_ID=0）を2回分（BUFF_ID=200）
		array_push(SCHEDULER, {
			SCOPE: "GLOBAL",
			REMAINING: 2,
			TYPE: "BUFF_START",
			BUFF_ID: 200,
			PAYLOAD: { EFFECT: "UNIT_HASTE", UNIT_ID: 0, MULT: 10.0 }
		});

		array_push(SCHEDULER, {
			SCOPE: "UNIT",
			REMAINING: 2, // Kasenが2回行動したら解除
			TYPE: "BUFF_END",
			BUFF_ID: 200,
			PAYLOAD: { UNIT_ID: 0 }
		});
		*/
	}
	//show_debug_message("NEXT ACTOR: {0}", next_actor_name);
	//show_debug_message("SCHEDULE:");
	//show_debug_message(SCHEDULER);
	//show_debug_message("STATE:");
	//show_debug_message(STATE);
	
	var entries = preview_turn_entries(UNITS, SCHEDULER, STATE, 20, !true);
	ENTRIES = entries;
	//show_debug_message(ENTRIES);
	
	with (obj_turn_ui_controller) {
	    update_cards(entries);
	}
	
	count += 1;
}
else if (keyboard_check_pressed(vk_space)) {
	show_debug_message("SPELLCARD!");
	array_push(SCHEDULER, {
		SCOPE: "GLOBAL",
		REMAINING: 1,              // 6手後に出す、など
		TYPE: "CARD_EVENT",
		EVENT_ID: 9100,
		PAYLOAD: { NAME: "ENEMY REINFORCEMENTS!", TEAM: "ENEMY" },
		BUFF_ID: -1,
	});
	
	var entries = preview_turn_entries(UNITS, SCHEDULER, STATE, 20, !true);
	ENTRIES = entries;
	//show_debug_message(ENTRIES);
	
	with (obj_turn_ui_controller) {
	    update_cards(entries);
	}
}