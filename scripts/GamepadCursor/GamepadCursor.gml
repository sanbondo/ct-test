/// GamepadCursor_init()
/// Initialize gamepad cursor input state (call once, e.g., oApp.Create)
function GamepadCursor_init() {
    global.GamepadCursor = {
        // Timings (ms expressed in frames @60fps: 60ms ≈ 4f)
        initial_delay_frames: 12,   // ≈200 ms before first repeat
        repeat_frames_slow:   6,    // ≈100 ms (stick light press)
        repeat_frames_fast:   3,    // ≈ 50 ms (stick hard press)
        accel_threshold:      0.85, // magnitude to switch to fast repeat
        diag_threshold:       0.35, // min magnitude to accept diagonal
        deadzone:             0.20, // stick deadzone
        // Internal
        hold_frames: 0,
        repeat_timer: 0,
        last_dir: {di:0, dj:0},
        repeats: 0,
    };
}

/// GamepadCursor_to_axial(sx, sy, diag_threshold) -> {di, dj}
/// Convert left-stick (sx,sy) in [-1,1] to iso grid step(s).
/// Returns integer step of size 1 in axial grid (can be diagonal with 2 steps).
function GamepadCursor_to_axial(_sx, _sy, _diag_th) {
    // Note: In GM, up on the stick is negative sy.
    var sx = _sx;
    var sy = _sy;

    // Primary 4-way intent based on dominant axis
    var ax = abs(sx);
    var ay = abs(sy);

    var di = 0;
    var dj = 0;

    if (ay >= ax) {
        // Vertical dominates: Up/Down → (0, -/+1)
        if (sy <= -0.0001) dj = -1; // Up
        else if (sy >= 0.0001) dj = 1; // Down
    } else {
        // Horizontal dominates: Left/Right → (-/+1, 0)
        if (sx <= -0.0001) di = -1; // Left
        else if (sx >= 0.0001) di = 1; // Right
    }

    // Allow diagonals if both axes have enough intent
    if (ax > _diag_th && ay > _diag_th) {
        // Choose the leading axis as above, then add the secondary
        // This makes NE, NW, SE, SW feel natural on a stick.
        if (sy <= -0.0001) dj = -1; else if (sy >= 0.0001) dj = dj == 0 ? 1 : dj;
        if (sx <= -0.0001) di = di == 0 ? -1 : di; else if (sx >= 0.0001) di = di == 0 ? 1 : di;
    }

    return { "di": di, "dj": dj };
}

/// GamepadCursor_update()
/// Call this once per Step (e.g., from oCursor.Step or your scene controller).
/// Emits Cursor/Move actions with repeat behavior that feels like a D-pad,
/// but also supports analog angle (incl. diagonals).
function GamepadCursor_update() {
    var gp = 0; // gamepad index (0 = first pad)
    var st = global.GamepadCursor;
    if (is_undefined(st)) { GamepadCursor_init(); st = global.GamepadCursor; }

    // --- Gather inputs: left stick + D-pad as digital ---
    var sx = gamepad_axis_value(gp, gp_axislh); // -1..1
    var sy = gamepad_axis_value(gp, gp_axislv); // -1..1

    // D-pad overrides stick if pressed (more discrete feel)
    var d_up    = gamepad_button_check(gp, gp_padu);
    var d_down  = gamepad_button_check(gp, gp_padd);
    var d_left  = gamepad_button_check(gp, gp_padl);
    var d_right = gamepad_button_check(gp, gp_padr);

    if (d_up || d_down || d_left || d_right) {
        sx = (d_right ? 1 : 0) + (d_left ? -1 : 0);
        sy = (d_down ? 1 : 0) + (d_up   ? -1 : 0);
    }

    // Deadzone
    var mag = point_distance(0,0, sx, sy);
    if (mag < st.deadzone) {
        // Reset repeat state when stick returns to center
        st.hold_frames = 0;
        st.repeat_timer = 0;
        st.repeats = 0;
        st.last_dir = {di:0, dj:0};
        return;
    }

    // Direction from stick/D-pad
    var dir = GamepadCursor_to_axial(sx, sy, st.diag_threshold);

    // If no meaningful direction, bail
    if (dir.di == 0 && dir.dj == 0) {
        st.hold_frames = 0;
        st.repeat_timer = 0;
        st.repeats = 0;
        st.last_dir = {di:0, dj:0};
        return;
    }

    // Holding the same direction?
    var same_dir = (dir.di == st.last_dir.di) && (dir.dj == st.last_dir.dj);

    if (!same_dir) {
        // Fresh direction → immediate step, then start timing
        GamepadCursor__emit_move(dir.di, dir.dj);
        st.last_dir = dir;
        st.hold_frames = 1;
        st.repeats = 0;
        st.repeat_timer = st.initial_delay_frames;
        return;
    }

    // Same direction held: tick timers & decide repeats
    st.hold_frames += 1;

    // Choose repeat cadence based on magnitude (soft press slower, hard press faster)
    var cadence = (mag >= st.accel_threshold) ? st.repeat_frames_fast : st.repeat_frames_slow;

    if (st.repeat_timer > 0) {
        st.repeat_timer -= 1;
    } else {
        // Fire a repeat step
        GamepadCursor__emit_move(dir.di, dir.dj);
        st.repeats += 1;
        st.repeat_timer = cadence;
    }
}

/// Internal helper: emit a move (dispatch-first, fallback direct call)
function GamepadCursor__emit_move(_di, _dj) {
    if (function_exists(dispatch)) {
        dispatch("Cursor/Move", { di: _di, dj: _dj });
    } else if (function_exists(World_try_move_cursor)) {
        World_try_move_cursor(_di, _dj);
    } else if (function_exists(Cursor_try_move)) {
        Cursor_try_move(_di, _dj);
    } else {
        // Last-resort: find oCursor and nudge its i,j directly (not recommended long term)
        var c = instance_find(oCursor, 0);
        if (instance_exists(c)) {
            c.i = clamp(c.i + _di, 0, max(0, global.Map.W - 1));
            c.j = clamp(c.j + _dj, 0, max(0, global.Map.H - 1));
        }
    }
}
