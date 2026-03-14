/// ---------------------------
/// Helpers: make stat arrays
/// ---------------------------
function stats_make_zero() {
    var a = array_create(e__STATUS_STAT.COUNT, 0);
    return a;
}

function stats_copy(src) {
    var a = array_create(e__STATUS_STAT.COUNT, 0);
    for (var i = 0; i < e__STATUS_STAT.COUNT; i++) a[i] = src[i];
    return a;
}


/// ---------------------------
/// Calc BaseAtLevel (table-based)
/// - If growth table exists for a stat: use table[level]
/// - Else: base_lv1[stat]
/// ---------------------------
function unit_calc_base_at_level(unit_id, level) {
    var def = global.UNIT_DB[unit_id];
    var lv = clamp(level, 1, def.max_level);

    var base = stats_make_zero();
    for (var s = 0; s < STAT.COUNT; s++) {
        var tbl = def.growth_table[s];
        if (is_array(tbl)) base[s] = tbl[lv];
        else base[s] = def.base_lv1[s];
    }
    return base;
}

/// ---------------------------
/// Effect / Modifier structures
/// ---------------------------
/// modifier = {
///   stat, op, value,
///   priority,         // used for OVERRIDE / FINAL_OVERRIDE winner selection
///   stackPolicy,      // STACK_ADD / STACK_MAX / ...
///   groupKey          // e.g., "ATK_PCT_BUFF", "MOVE_LOCK", "HIT_FIX"
/// }
///
/// effect = {
///   effectId,         // unique id string
///   sourceTag,        // EFFECT_TAG
///   durationType,     // "permanent" / "turns" / "while_on_tile" etc.
///   remaining,        // turns remaining if durationType=="turns"
///   appliedOrder,     // increasing integer for REPLACE
///   conditionsFn,     // function(unit) -> bool (can be undefined)
///   modifiers         // array of modifier structs
/// }
function modifier_make(_stat, _op, _value, _groupKey, _stackPolicy, _priority) {
    return {
        stat: _stat,
        op: _op,
        value: _value,
        groupKey: _groupKey,
        stackPolicy: _stackPolicy,
        priority: _priority
    };
}

/// A simple effectId convention: "<sourceTag>:<name>:<originId>:<extra>"
function effect_make(_effectId, _sourceTag, _durationType, _remaining, _conditionsFn, _modifiers) {
    return {
        effectId: _effectId,
        sourceTag: _sourceTag,
        durationType: _durationType,
        remaining: _remaining,
        appliedOrder: 0, // set on add
        conditionsFn: _conditionsFn,
        modifiers: _modifiers
    };
}

/// ---------------------------
/// Unit runtime structure
/// ---------------------------
function unit_create_runtime(unit_id, level) {
    var u = {
        unitId: unit_id,
        level: level,

        // runtime
        effects: [],              // all effects live here
        effectsById: {},          // quick lookup (effectId -> index) for UNIQUE behavior
        appliedOrderCounter: 0,

        dirtyStats: true,
        baseStats: stats_make_zero(),
        computedStats: stats_make_zero(),

        // resources (optional)
        hpCurrent: 0,
        mpCurrent: 0
    };

    // initial base + computed
    u.baseStats = unit_calc_base_at_level(unit_id, level);
    u.computedStats = stats_copy(u.baseStats);
    u.hpCurrent = u.computedStats[STAT.HP_MAX];
    u.mpCurrent = u.computedStats[STAT.MP_MAX];

    return u;
}

function unit_mark_dirty(u) {
    u.dirtyStats = true;
}

/// ---------------------------
/// Add / Remove effects
/// - UNIQUE: if effectId exists, replace that effect (safe for aura/tile)
/// - STACK_REFRESH: if same groupKey exists (optional behavior) -> refresh duration
///   (Here we implement refresh by effectId only; groupKey refresh is a choice.)
/// ---------------------------
function unit_add_effect(u, eff) {
    // enforce appliedOrder
    u.appliedOrderCounter += 1;
    eff.appliedOrder = u.appliedOrderCounter;

    // UNIQUE by effectId
    if (!is_undefined(u.effectsById[eff.effectId])) {
        var idx = u.effectsById[eff.effectId];
        u.effects[idx] = eff;
        unit_mark_dirty(u);
        return;
    }

    array_push(u.effects, eff);
    u.effectsById[eff.effectId] = array_length(u.effects) - 1;
    unit_mark_dirty(u);
}

function unit_remove_effect_by_id(u, effectId) {
    if (is_undefined(u.effectsById[effectId])) return;

    var idx = u.effectsById[effectId];

    // swap-remove for O(1)
    var last = array_length(u.effects) - 1;
    if (idx != last) {
        var moved = u.effects[last];
        u.effects[idx] = moved;
        u.effectsById[moved.effectId] = idx;
    }
    array_pop(u.effects);
    delete u.effectsById[effectId];

    unit_mark_dirty(u);
}

/// Remove by tag (e.g., dispel all debuffs)
function unit_remove_effects_by_tag(u, tag) {
    // iterate backward to remove safely
    for (var i = array_length(u.effects) - 1; i >= 0; i--) {
        if (u.effects[i].sourceTag == tag) {
            unit_remove_effect_by_id(u, u.effects[i].effectId);
        }
    }
}

/// Tick turn durations
function unit_tick_turn_effects(u) {
    var changed = false;
    for (var i = array_length(u.effects) - 1; i >= 0; i--) {
        var eff = u.effects[i];
        if (eff.durationType == "turns") {
            eff.remaining -= 1;
            if (eff.remaining <= 0) {
                unit_remove_effect_by_id(u, eff.effectId);
                changed = true;
            } else {
                u.effects[i] = eff;
            }
        }
    }
    if (changed) unit_mark_dirty(u);
}

/// ---------------------------
/// Collect active modifiers (condition + duration)
/// ---------------------------
function unit_is_effect_active(u, eff) {
    // duration check
    if (eff.durationType == "turns" && eff.remaining <= 0) return false;

    // conditions check
    if (!is_undefined(eff.conditionsFn)) {
        if (!eff.conditionsFn(u)) return false;
    }
    return true;
}

/// ---------------------------
/// Aggregation core
/// We aggregate per stat, per op, per groupKey respecting stackPolicy.
/// Then apply pipeline:
///  base -> OVERRIDE -> MUL -> ADD -> CLAMP -> FINAL_OVERRIDE -> FINAL_CLAMP/ROUND
/// ---------------------------

function agg_init_for_stats() {
    // For each stat, store:
    // overrides[groupKey] -> winner modifier
    // finalOverrides[groupKey] -> winner modifier
    // adds[groupKey] -> aggregated value (sum/max/etc)
    // muls[groupKey] -> aggregated value (product/max/etc)
    var agg = [];
    for (var s = 0; s < STAT.COUNT; s++) {
        agg[s] = {
            overrides: {},
            finalOverrides: {},
            adds: {},
            muls: {}
        };
    }
    return agg;
}

/// Compare two modifiers for OVERRIDE winner
function mod_better_override(a, b) {
    // return true if a is better than b
    if (is_undefined(b)) return true;
    if (a.priority != b.priority) return a.priority > b.priority;
    // tie-break: later appliedOrder wins? but appliedOrder not on modifier; we can store in modifier value if needed.
    return false;
}

/// Apply stack policy to ADD/MUL buckets (values only)
function stack_apply_value(existing, incoming, stackPolicy, op) {
    if (is_undefined(existing)) {
        // initialize for MUL to 1? We'll store first incoming as base for simplicity.
        return incoming;
    }

    switch (stackPolicy) {
        case STACK_POLICY.STACK_ADD:
            if (op == OP.MUL) return existing * incoming;
            else return existing + incoming;

        case STACK_POLICY.STACK_MUL:
            // alias; treat same as above
            if (op == OP.MUL) return existing * incoming;
            else return existing + incoming;

        case STACK_POLICY.STACK_MAX:
            return max(existing, incoming);

        case STACK_POLICY.STACK_MIN:
            return min(existing, incoming);

        case STACK_POLICY.STACK_REPLACE:
            // REPLACE should be resolved earlier with appliedOrder;
            // Here we just take incoming (assumes incoming processed in correct order)
            return incoming;

        default:
            // fallback: additive/product
            if (op == OP.MUL) return existing * incoming;
            else return existing + incoming;
    }
}

/// Build aggregation from active effects
function unit_aggregate_modifiers(u) {
    var agg = agg_init_for_stats();

    // We'll process effects in appliedOrder ascending for REPLACE semantics
    // (simple insertion order is close; to be safe, do a lightweight selection pass if needed)
    // Here: effects are already appended; replacements update order. We'll just iterate and use stackPolicy logic.

    var ecount = array_length(u.effects);
    for (var i = 0; i < ecount; i++) {
        var eff = u.effects[i];
        if (!unit_is_effect_active(u, eff)) continue;

        var mcount = array_length(eff.modifiers);
        for (var j = 0; j < mcount; j++) {
            var m = eff.modifiers[j];
            var s = m.stat;
            var key = m.groupKey;

            switch (m.op) {
                case OP.OVERRIDE:
                {
                    var existing = agg[s].overrides[key];
                    if (mod_better_override(m, existing)) agg[s].overrides[key] = m;
                } break;

                case OP.FINAL_OVERRIDE:
                {
                    var existingF = agg[s].finalOverrides[key];
                    if (mod_better_override(m, existingF)) agg[s].finalOverrides[key] = m;
                } break;

                case OP.ADD:
                {
                    var existingA = agg[s].adds[key];
                    agg[s].adds[key] = stack_apply_value(existingA, m.value, m.stackPolicy, OP.ADD);
                } break;

                case OP.MUL:
                {
                    var existingM = agg[s].muls[key];
                    agg[s].muls[key] = stack_apply_value(existingM, m.value, m.stackPolicy, OP.MUL);
                } break;
            }
        }
    }

    return agg;
}

/// Optional: clamp rules (you can expand per-stat)
function unit_apply_clamp(stats) {
    // Example clamps:
    stats[STAT.MOVE] = max(0, stats[STAT.MOVE]);       // allow 0 for paralysis, etc.
    stats[STAT.HIT]  = clamp(stats[STAT.HIT], 0, 100);
    stats[STAT.EVA]  = clamp(stats[STAT.EVA], 0, 95);
    stats[STAT.AGI]  = max(1, stats[STAT.AGI]);
    return stats;
}

/// Apply aggregation pipeline to base
function unit_apply_pipeline(baseStats, agg) {
    var out = stats_copy(baseStats);

    // 1) OVERRIDE (normal)
    for (var s = 0; s < STAT.COUNT; s++) {
        var mapO = agg[s].overrides;
        var keys = variable_struct_get_names(mapO);
        var klen = array_length(keys);

        if (klen > 0) {
            // If multiple override groups exist, define behavior:
            // - usually overrides should be unique groupKey per stat; but if multiple exist, pick highest priority among them.
            var best = undefined;
            for (var i = 0; i < klen; i++) {
                var m = mapO[keys[i]];
                if (mod_better_override(m, best)) best = m;
            }
            if (!is_undefined(best)) out[s] = best.value;
        }
    }

    // 2) MUL (product across groups)
    for (var s = 0; s < STAT.COUNT; s++) {
        var mapM = agg[s].muls;
        var keysM = variable_struct_get_names(mapM);
        var klenM = array_length(keysM);

        var mul = 1.0;
        for (var i = 0; i < klenM; i++) {
            mul *= mapM[keysM[i]];
        }
        out[s] *= mul;
    }

    // 3) ADD (sum across groups)
    for (var s = 0; s < STAT.COUNT; s++) {
        var mapA = agg[s].adds;
        var keysA = variable_struct_get_names(mapA);
        var klenA = array_length(keysA);

        var add = 0.0;
        for (var i = 0; i < klenA; i++) {
            add += mapA[keysA[i]];
        }
        out[s] += add;
    }

    // 4) CLAMP
    out = unit_apply_clamp(out);

    // 5) FINAL_OVERRIDE
    for (var s = 0; s < STAT.COUNT; s++) {
        var mapF = agg[s].finalOverrides;
        var keysF = variable_struct_get_names(mapF);
        var klenF = array_length(keysF);

        if (klenF > 0) {
            var bestF = undefined;
            for (var i = 0; i < klenF; i++) {
                var m = mapF[keysF[i]];
                if (mod_better_override(m, bestF)) bestF = m;
            }
            if (!is_undefined(bestF)) out[s] = bestF.value;
        }
    }

    // 6) FINAL_CLAMP & ROUNDING (if you want)
    out = unit_apply_clamp(out);

    // Example rounding: keep stats integer
    for (var s = 0; s < STAT.COUNT; s++) out[s] = floor(out[s]);

    return out;
}

/// ---------------------------
/// Rebuild entry points
/// ---------------------------
function unit_rebuild_stats(u) {
    // base at current level
    u.baseStats = unit_calc_base_at_level(u.unitId, u.level);

    // aggregate from active effects
    var agg = unit_aggregate_modifiers(u);

    // apply pipeline
    var prevMaxHP = u.computedStats[STAT.HP_MAX];
    var prevMaxMP = u.computedStats[STAT.MP_MAX];

    u.computedStats = unit_apply_pipeline(u.baseStats, agg);
    u.dirtyStats = false;

    // clamp current resources to new max
    var newMaxHP = u.computedStats[STAT.HP_MAX];
    var newMaxMP = u.computedStats[STAT.MP_MAX];

    // Policy: if max decreases, clamp down; if increases, keep current
    if (u.hpCurrent > newMaxHP) u.hpCurrent = newMaxHP;
    if (u.mpCurrent > newMaxMP) u.mpCurrent = newMaxMP;

    // Optional: if this is first build, fill to max
    if (prevMaxHP == 0) u.hpCurrent = newMaxHP;
    if (prevMaxMP == 0) u.mpCurrent = newMaxMP;
}

function unit_ensure_stats(u) {
    if (u.dirtyStats) unit_rebuild_stats(u);
}

/// ---------------------------
/// Example: create + add effects
/// ---------------------------
function demo_unit_system() {
    init_unit_db_example();

    var u = unit_create_runtime("reimu", 5);

    // Equip: MOVE +1 (ADD, unique-ish group)
    var eff_equip_boots = effect_make(
        "equip:boots:reimu",
        EFFECT_TAG.EQUIP,
        "permanent",
        -1,
        undefined,
        [
            modifier_make(STAT.MOVE, OP.ADD, 1, "MOVE_ADD_EQUIP", STACK_POLICY.STACK_ADD, 0)
        ]
    );
    unit_add_effect(u, eff_equip_boots);

    // Passive skill: ATK x1.10 (MUL)
    var eff_skill_aura = effect_make(
        "skill:bravery:reimu",
        EFFECT_TAG.SKILL,
        "permanent",
        -1,
        undefined,
        [
            modifier_make(STAT.ATK, OP.MUL, 1.10, "ATK_MUL_PASSIVE", STACK_POLICY.STACK_ADD, 0)
        ]
    );
    unit_add_effect(u, eff_skill_aura);

    // Stage start buff: ATK +5 (ADD, 3 turns)
    var eff_stage_buff = effect_make(
        "buff:stage_start_atk:reimu",
        EFFECT_TAG.BUFF,
        "turns",
        3,
        undefined,
        [
            modifier_make(STAT.ATK, OP.ADD, 5, "ATK_ADD_BUFF", STACK_POLICY.STACK_ADD, 0)
        ]
    );
    unit_add_effect(u, eff_stage_buff);

    // Debuff: paralysis MOVE=0 (FINAL_OVERRIDE with high priority)
    var eff_paralysis = effect_make(
        "debuff:paralysis:reimu",
        EFFECT_TAG.DEBUFF,
        "turns",
        2,
        undefined,
        [
            modifier_make(STAT.MOVE, OP.FINAL_OVERRIDE, 0, "MOVE_LOCK", STACK_POLICY.STACK_MAX, 100)
        ]
    );
    unit_add_effect(u, eff_paralysis);

    // Conditional: HP <= 50% then DEF +10 (ADD)
    var eff_guts = effect_make(
        "skill:guts:reimu",
        EFFECT_TAG.SKILL,
        "permanent",
        -1,
        function(_u) {
            unit_ensure_stats(_u); // ensure we have HP_MAX
            return (_u.hpCurrent * 2 <= _u.computedStats[STAT.HP_MAX]);
        },
        [
            modifier_make(STAT.DEF, OP.ADD, 10, "DEF_ADD_GUTS", STACK_POLICY.STACK_ADD, 0)
        ]
    );
    unit_add_effect(u, eff_guts);

    // Now compute
    unit_ensure_stats(u);

    // Debug print
    show_debug_message("HP_MAX=" + string(u.computedStats[STAT.HP_MAX]));
    show_debug_message("ATK=" + string(u.computedStats[STAT.ATK]));
    show_debug_message("DEF=" + string(u.computedStats[STAT.DEF]));
    show_debug_message("MOVE=" + string(u.computedStats[STAT.MOVE]));

    // Turn tick example
    unit_tick_turn_effects(u);
    unit_mark_dirty(u);
    unit_ensure_stats(u);
}

/// ============================================================================
/// Notes / knobs you can adjust quickly:
/// - OVERRIDE behavior: currently "pick best among override groups by priority"
///   If you want multiple override groups to apply to different "subfields",
///   encode that into stat or separate stats.
/// - STACK_REFRESH: if you want refresh by groupKey, add logic in unit_add_effect.
/// - Rounding: currently floors all stats; you might prefer round() or per-stat.
/// - FINAL_CLAMP: you can choose whether FINAL_OVERRIDE should bypass clamp.
/// ============================================================================