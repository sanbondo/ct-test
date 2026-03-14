/// objBattleController : Step
var ph = peek_phase();
if (is_undefined(ph)) exit;

// 更新
ph.update(self, global.ctx);

// フェーズ終了なら遷移
if (ph.is_done) {
    var r = ph.result;

    pop_phase();

    // ここで「次に何をpushするか」を一元管理
    if (r == "to_setup") {
        push_phase(new PhaseSetup());
    }
    else if (r == "to_run") {
        push_phase(new PhaseRun());
    }
    else if (r == "push_player") {
        var e = global.ctx.next_entry;
        push_phase(new PhasePlayerTurn(e.payload.instanceId));
    }
    else if (r == "push_enemy") {
        var e2 = global.ctx.next_entry;
        push_phase(new PhaseEnemyTurn(e2.payload.instanceId));
    }
    else if (r == "push_event") {
        var e3 = global.ctx.next_entry;
        push_phase(new PhaseEvent(e3.EVENT_ID, "card"));
    }
    else if (r == "to_teardown") {
        push_phase(new PhaseTeardown());
    }
    else if (r == "to_exit") {
        push_phase(new PhaseExit());
    }
    else if (r == "resume") {
        // 何もpushしない：pop後に自然に親Phaseへ戻る
        // ただしスタックが空ならRUNに戻す等も可能
        if (is_undefined(peek_phase())) push_phase(new PhaseRun());
    }
    else {
        // 想定外
        LOG("Unknown phase result: " + string(r));
        if (is_undefined(peek_phase())) push_phase(new PhaseExit());
    }
}