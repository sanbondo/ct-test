/// scr_battle_core.gml

function LOG(_msg) {
    show_debug_message("[BATTLE] " + string(_msg));
}

function StackCreate() {
    return { items: [] };
}

function stack_len(_st) {
    return array_length(_st.items);
}

function stack_push(_st, _v) {
    array_push(_st.items, _v);
}

function stack_pop(_st) {
    if (array_length(_st.items) <= 0) return undefined;
    return array_pop(_st.items);
}

function stack_peek(_st) {
    var n = array_length(_st.items);
    if (n <= 0) return undefined;
    return _st.items[n - 1];
}