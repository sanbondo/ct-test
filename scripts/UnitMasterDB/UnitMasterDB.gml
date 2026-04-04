enum STAT { HP_MAX, MP_MAX, ATK, DEF, AGI, MOVE, HIT, EVA, COUNT }

function UnitData (_unit_id, params={}) constructor {
	unitId = _unit_id;
	hpMax = 1000;
	mpMax = 100;
	atk = 0;
	def = 0;
	hit = 0;
	eva = 0;
	
	agi = 10 + random(10);
	mov = 4;
	base_count = 3;

    abilities = []; // abilityIds

    var keys = variable_struct_get_names(params);
    for (var i=0; i<array_length(keys); i++) {
        var key = keys[i];
        if (variable_struct_exists(self, key)) {
            variable_struct_set(self, key, params[$ key]);
        }
    }
};


function UnitMasterDB(_source) : DataDBBase("UnitMaster", _source) constructor {
    /// Optional normalization hook:
    /// Ensure fields exist, precompute helpers, etc.
    parse_record = function(r) {
        // ensure growth_table length
        // if (!is_array(r.growth_table)) r.growth_table = array_create(STAT.COUNT, undefined);

        // ensure base_lv1 length
        // if (!is_array(r.base_lv1)) r.base_lv1 = array_create(STAT.COUNT, 0);

        return r;
    };

    load_mock = function() {
        clear();

        add_records([
			new UnitData("Reimu", { hpMax: 1000, mpMax: 150, atk: 60, def: 40, agi: 20, abilities: ["TEST_ABILITY_1"] }),
			new UnitData("Marisa", { hpMax: 1100, mpMax: 200, atk: 90, def: 40, agi: 25, abilities: ["TEST_ABILITY_1"] }),
			new UnitData("Kasen", { hpMax: 1400, mpMax: 180, atk: 90, def: 60, agi: 15, abilities: ["TEST_ABILITY_1", "TEST_ABILITY_2"] }),
			new UnitData("Kedama", { hpMax: 900, mpMax: 120, atk: 65, def: 45, agi: 20, abilities: ["TEST_ABILITY_1"] }),
		], "unitId");

        is_loaded = true;
        source = "mock";
    };

    /// Optional: validation
    validate = function() {
        // Example: must have at least 1 record
        return array_length(list_keys()) > 0;
    };
	
	if (!is_undefined(_source)) {
		load({ mode: _source });
	}
}