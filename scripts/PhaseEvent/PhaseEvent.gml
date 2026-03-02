// ---------------------------
// EVENT PHASE
// ---------------------------
function PhaseEvent(_event_id, _kind) : PhaseBase("EVENT") constructor {
    event_id = _event_id;
    kind = _kind; // "card" or "interrupt" など

    can_accept_input = true;

    _enter = function(ctrl, ctx) {
        _super_enter(ctrl, ctx);

        base_layers = [
            new LayerDebugText("ev1", "EVENT id=" + string(event_id) + " kind=" + string(kind), 20, 20),
            new LayerDebugText("ev2", "This phase occupies the screen. (mock)", 20, 40),
        ];

        // イベント開始
        ctrl.event_runner.start(event_id, ctx);

        // 会話枠っぽいoverlayを出す（イベントUIはoverlayで持つ想定）
        push_overlay(ctrl, ctx, new OverlaySlideDialog("Dialog", "Event is running..."));
    };

    update = function(ctrl, ctx) {
        // overlayがある間も、EventRunner自体は進めたいならここで進める
        // （今回はモックなので毎フレーム進める）
        var r = ctrl.event_runner.step(ctx);

        // overlay/actionの標準ルール
        _super_update(ctrl, ctx);

        // EventRunnerが終わったらPhase終了（overlayは閉じきってなくても良い/悪いは設計次第）
        if (r.done) {
            is_done = true;
            result = "resume"; // popで元Phaseへ戻る
        }
    };
}