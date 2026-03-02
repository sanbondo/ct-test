// ---------------------------
// Base Layer (常時描画レイヤ)
// ---------------------------
function LayerBase(_name) constructor {
    name = _name;

    _super_update = function(ctrl, ctx) {
        // デフォルトは何もしない
    };

    _super_draw = function(ctrl, ctx) {
        // デフォルトは何もしない
    };
}

// 文字を画面に出すだけのLayer
function LayerDebugText(_name, _text, _x, _y) : LayerBase(_name) constructor {
    text = _text;
    x = _x; y = _y;
	
	update = _super_update;

    draw = function(ctrl, ctx) {
        draw_text(x, y, text);
    };
}