class PatriarchScoreboardGameRules extends GameRules;

var PatriarchScoreboard ParentMutator;

function Timer() {
	ParentMutator.SpamPatriarchScoreboardEntries();
}

function ScoreKill(Controller Killer, Controller Killed) {
	if (ZombieBoss(Monster(Killed.Pawn)) != None) {
		if (ParentMutator.BOnBossKill == 1 || ParentMutator.BOnBossKill == 3)
			ParentMutator.bProgressMessage = True;
		else {
			ParentMutator.ClearProgressMessages();
			ParentMutator.bProgressMessage = False;
		}
		if (ParentMutator.BOnBossKill == 2 || ParentMutator.BOnBossKill == 3)
			ParentMutator.bBroadcastMessage = True;
		else
			ParentMutator.bBroadcastMessage = False;
		SetTimer(0.1, False);
	}
	Super.ScoreKill(Killer, Killed);
}

function int NetDamage(int OriginalDamage, int Damage, pawn injured, pawn instigatedBy, vector HitLocation, out vector Momentum, class<DamageType> DamageType) {
	local int RealDamage;
	local KFHumanPawn Player;
	local PlayerReplicationInfo PRI;
	Player = KFHumanPawn(instigatedBy);
	Damage = Super.NetDamage(OriginalDamage, Damage, injured, instigatedBy, HitLocation, Momentum, DamageType);
	RealDamage = Damage;
	if(Damage > injured.Health) RealDamage = injured.Health;
	if (Player != None && RealDamage > 0 && ZombieBoss(Injured) != None) {
		PRI = PlayerController(Player.Controller).PlayerReplicationInfo;
		if (PRI != None)
			ParentMutator.UpdatePatriarchScoreboardEntry(PRI.PlayerName, Damage);
	}
	return Damage;
}

function bool CheckEndGame(PlayerReplicationInfo Winner, string Reason) {
	if (ParentMutator.PatriarchScoreboardEntries.Length > 0) {
		if (ParentMutator.BOnMatchOver == 1 || ParentMutator.BOnMatchOver == 3)
			ParentMutator.bProgressMessage = True;
		else {
			ParentMutator.ClearProgressMessages();
			ParentMutator.bProgressMessage = False;
		}
		if (ParentMutator.BOnMatchOver == 2 || ParentMutator.BOnMatchOver == 3)
			ParentMutator.bBroadcastMessage = True;
		else
			ParentMutator.bBroadcastMessage = False;
		SetTimer(0.1, False);
	}
	if (NextGameRules != None)
		return NextGameRules.CheckEndGame(Winner, Reason);
	return True;
}
