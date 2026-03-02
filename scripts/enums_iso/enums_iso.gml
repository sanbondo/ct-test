enum e__Iso_Status {
	Idle,
	SelectMap,
	SelectMoveTarget,
	MoveUnit,
}

enum e__Iso_Step {
	Idle,
	Init,
	SelectPlayer,
	Enemy,
}

enum e__Cursor_Status {
	Active,
	Inactive,
}

enum e__InstanceType {
	Player,
	Enemy,
	Object,
}

enum e__AttackPriority {
	lowerHP,
	closer,
	higherHit,
};