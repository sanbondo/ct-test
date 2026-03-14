// Script assets have changed for v2.3.0 see
// https://help.yoyogames.com/hc/en-us/articles/360005277377 for more information
function db_init(){
	global.UnitMasterDB = new UnitMasterDB();
	global.UnitMasterDB.load_mock();
	
	global.SessionData = new SessionData("Test01");
}


function SessionData(_stageID) constructor {
	stageID = _stageID;
}