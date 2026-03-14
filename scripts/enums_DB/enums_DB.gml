/// ---------------------------
/// Constants / Enums
/// ---------------------------
enum e__STATUS_STAT {
    HP_MAX,
    MP_MAX,
    ATK,
    DEF,
	AGI,
    MOVE,
    HIT,
    EVA,
    COUNT
}

enum e__STATUS_OP {
    ADD,
    MUL,
    OVERRIDE,
    FINAL_OVERRIDE
}

enum e__STATUS_STACK_POLICY {
    // for the SAME groupKey & stat & op
    STACK_ADD,       // combine all (sum for ADD, product for MUL)
    STACK_MUL,       // same as STACK_ADD for MUL; ok to treat alias
    STACK_MAX,       // choose highest "value" (or highest effect strength)
    STACK_MIN,       // choose lowest value
    STACK_REPLACE,   // keep the "latest" (by appliedOrder) among same groupKey
    STACK_REFRESH,   // not used in aggregator; used when adding effects (duration refresh)
    STACK_UNIQUE     // uniqueness handled via effectId in unit_add_effect
}

/// (Optional) Tag for effects, useful for dispel categories etc.
enum e__STATUS_EFFECT_TAG {
    BUFF,
    DEBUFF,
    AURA,
    TILE,
    EQUIP,
    SKILL
}