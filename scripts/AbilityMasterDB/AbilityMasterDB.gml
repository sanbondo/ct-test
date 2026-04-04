#macro TARGETING_MODE_UNIT "UNIT"
#macro TARGETING_MODE_AREA "AREA"
#macro TARGETING_MODE_SELF "SELF"
#macro TARGETING_MODE_CELL "CELL"

#macro RANGE_SHAPE_NONE "NONE"
#macro RANGE_SHAPE_DIAMOND "DIAMOND"
#macro RANGE_SHAPE_SQUARE "SQUARE"
#macro RANGE_SHAPE_LINE "LINE"
#macro RANGE_SHAPE_CELLS "CELLS"


function StructBase() constructor {
    // copy params to self
	parse_args = function(_params) {
	    var keys = variable_struct_get_names(_params);
	    for (var i=0; i<array_length(keys); i++) {
	        var k = keys[i];
	        variable_struct_set(self, k, _params[$ k]);
	    }
	}
}


function AbilityTargeting(_params = {}) : StructBase() constructor {
    targetMode = TARGETING_MODE_UNIT;
    rangeMin = 1;
    rangeMax = 1;
    rangeShape = RANGE_SHAPE_DIAMOND;
    requireOccupied = true;
    allowEmpty = false;
    allowFriend = false;
	
	parse_args(_params);
}


function AbilityImpact(_params = {}) : StructBase() constructor {
    rangeMin = 0;
    rangeMax = 1;
    rangeShape = RANGE_SHAPE_NONE;
    targetCells = []; // [{x, y}, ...]

    fill_target_cells = function(_actor) {
        var board = global.BattleRuntime.board;
        switch(rangeShape) {
            case RANGE_SHAPE_DIAMOND:
                targetCells = board.analysis.get_cells_in_diamond(_actor.gridX, _actor.gridY, rangeMin, rangeMax);
                break;
        }
    }
	
	parse_args(_params);
}


function AbilityResolution(_params = {}) : StructBase() constructor {
    atk = 10;
	
	parse_args(_params);
}


function Ability(_abilityId, _params = {}) : StructBase() constructor {
    abilityId = _abilityId;
    name = "Test Attack Ability";

    targeting = new AbilityTargeting();
    impact = new AbilityImpact();
    effects = [];
    resolution = new AbilityResolution();

    animationId = "TEST_ANIMATION_1";
	
	parse_args(_params);
}


global.TargetingType = {
	TYPE: "Test",
}


function AbilityMasterDB(_source): DataDBBase("AbilityMasterDB", _source) constructor {
    load_mock = function() {
        clear();

        add_records([
            new Ability("TEST_ABILITY_1"),
            new Ability("TEST_ABILITY_2", {
                name: "Test Range Attack",
                targeting: new AbilityTargeting({
                    targetMode: TARGETING_MODE_CELL,
                    rangeMin: 1,
                    rangeMax: 3,
                    rangeShape: RANGE_SHAPE_DIAMOND,
                    requireOccupied: false,
                    allowEmpty: true,
                    allowFriend: true,
                }),
                impact: new AbilityImpact({
                    rangeMin: 0,
                    rangeMax: 1,
                    rangeShape: RANGE_SHAPE_DIAMOND,
                }),
            }),
        ], "abilityId");
		
		show_debug_message(data);

        is_loaded = true;
    }
	
	
	if (!is_undefined(_source)) {
		load({ mode: _source });
	}
}
