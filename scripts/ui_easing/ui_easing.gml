// Script assets have changed for v2.3.0 see
// https://help.yoyogames.com/hc/en-us/articles/360005277377 for more information
function ui_easing_init(){
	// 0..1 -> 0..1 (場合によっては少しはみ出す)
	global.Ease = {
	    linear: function(t) { return t; },

	    smoothstep: function(t) { return t*t*(3 - 2*t); },

	    // ちょい加速して減速（smoothstepより自然な定番）
	    inOutCubic: function(t) {
	        return (t < 0.5)
	            ? 4*t*t*t
	            : 1 - power(-2*t + 2, 3)/2;
	    },

	    // Overshoot/Back: 行き過ぎて戻る（UI向き）
	    outBack: function(t) {
	        var c1 = 1.70158;
	        var c3 = c1 + 1;
	        return 1 + c3*power(t - 1, 3) + c1*power(t - 1, 2);
	    },

	    // InOut Back（入る時も出る時も少し反発）
	    inOutBack: function(t) {
	        var c1 = 1.70158;
	        var c2 = c1 * 1.525;
	        if (t < 0.5) {
	            return (power(2*t, 2) * ((c2 + 1)*2*t - c2)) / 2;
	        } else {
	            return (power(2*t - 2, 2) * ((c2 + 1)*(2*t - 2) + c2) + 2) / 2;
	        }
	    },

	    // Elastic: びよーん（強いのでdur短め＆頻度低め推奨）
	    outElastic: function(t) {
	        if (t == 0) return 0;
	        if (t == 1) return 1;
	        var c4 = (2*pi) / 3;
	        return power(2, -10*t) * sin((t*10 - 0.75)*c4) + 1;
	    }
	};
}