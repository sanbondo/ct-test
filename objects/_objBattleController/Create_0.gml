/// objBattleController : Create

// UI描画はGUIでやる
// ※ Draw GUIイベントを使う想定（下に書く）

// ctx（共有状態）
global.ctx = {
    turn_count: 0,
    max_turn: 10,
    end_reason: "",
    next_entry: undefined,
    current_turn: undefined,
	
	players: [],
	playerByUnitId: {},
	enemies: [],
	enemyByUnitId: {},
};

// Managers
//turn_manager = new TurnManagerMock();
turn_manager = new HybridTurnManager();
event_runner = new EventRunnerMock();

// PhaseStack
phase_stack = StackCreate();

// push/pop helpers（Phaseがctrl.push_phaseを呼べるように）
push_phase = function(ph) {
    stack_push(phase_stack, ph);
    ph._enter(self, global.ctx);
};
pop_phase = function() {
    var ph = stack_pop(phase_stack);
    if (!is_undefined(ph)) ph._exit(self, global.ctx);
    return ph;
};
peek_phase = function() {
    return stack_peek(phase_stack);
};

// start
push_phase(new PhaseEnter());