class PatriarchScoreboard extends Mutator
	config(PatriarchScoreboard);

struct PatriarchScoreboardEntry {
	var string PlayerName;
	var int DamageDealt;
};

var array<PatriarchScoreboardEntry> PatriarchScoreboardEntries;
var bool bProgressMessage, bBroadcastMessage;
var string NameCode, NumberCode, TitleCode;
var config string TitleText, ThousandsSeparator, EntryText;
var config color NameColour, NumberColour, TitleColour;
var config byte BNumberDisplay, BResultsDisplay, BOnBossKill, BOnMatchOver;

static function FillPlayInfo(PlayInfo PlayInfo) {
	Super.FillPlayInfo(PlayInfo);
	PlayInfo.AddSetting("Patriarch Scoreboard", "TitleText",		"Title text",			0, 1,	"Text",		"256");
	PlayInfo.AddSetting("Patriarch Scoreboard", "EntryText",		"Entry text",			0, 2,	"Text",		"256");
	PlayInfo.AddSetting("Patriarch Scoreboard", "BOnBossKill",		"On boss kill",			0, 3,	"Select",	"0;Do nothing;1;Progress message;2;Chat message;3;Both messages");
	PlayInfo.AddSetting("Patriarch Scoreboard", "BOnMatchOver",		"On match over",		0, 4,	"Select",	"0;Do nothing;1;Progress message;2;Chat message;3;Both messages");
	PlayInfo.AddSetting("Patriarch Scoreboard", "BNumberDisplay",		"Damage display",		0, 5,	"Select",	"0;Raw numbers;1;Separated thousands;2;Abbreviate");
	PlayInfo.AddSetting("Patriarch Scoreboard", "ThousandsSeparator",	"Thousands separator",		0, 6,	"Text",		"1");
}

static event string GetDescriptionText(string Property) {
	switch (Property) {
		case "TitleText":
			return "The title text is shown above the results. %totaldamage% gets replaced with the total amount of damage dealt to patriarch.";
		case "EntryText":
			return "Entry text. %playername% gets replaced with player's name, %damage% gets replaced with player's damage and %percentage% gets replaced with the percentage of total damage the player dealt.";
		case "BNumberDisplay":
			return "Raw numbers: 12345, Separated thousands; 12"$ThousandsSeparator$"345 & Abbreviate: 12"$ThousandsSeparator$"3k.";
		case "ThousandsSeparator":
			return "Thousands separator is used to chop long numbers into more easily readable bits.";
		case "BOnBossKill":
			return "Progress message shows up in the middle of the screen, chat message in the chat area. Progress message gets cleared if on match over is set to do nothing or chat message.";
		case "BOnMatchOver":
			return "Progress message shows up in the middle of the screen, chat message in the chat area.";
		default:
			return Super.GetDescriptionText(Property);
	}
}

function SpamPatriarchScoreboardEntries() {
	local controller C;
	local int i, x, TotalDamage;
	local string Message, Title;
	local array<PatriarchScoreboardEntry> SortedScores;
	if (!bBroadcastMessage && !bProgressMessage)
		return;
	for (i = 0; i < PatriarchScoreboardEntries.Length; ++i) {
		for (x = 0; x < SortedScores.Length; ++x) {
			if (PatriarchScoreboardEntries[i].DamageDealt > SortedScores[x].DamageDealt)
				break;
		}
		TotalDamage += PatriarchScoreboardEntries[i].DamageDealt;
		SortedScores.Insert(x, 1);
		SortedScores[x].PlayerName = PatriarchScoreboardEntries[i].PlayerName;
		SortedScores[x].DamageDealt = PatriarchScoreboardEntries[i].DamageDealt;
	}
	Title = TitleCode$Repl(TitleText, "%totaldamage%", NumberCode$ProcessNumber(TotalDamage)$TitleCode);
	for (C = Level.ControllerList; C != None; C = C.nextController) {
		if (C.IsA('PlayerController')) {
			PlayerController(C).ClearProgressMessages();
			PlayerController(C).SetProgressTime(30);
			SendPatriarchMessage(C, 0, Title);
			for (i = 0; i < SortedScores.Length; ++i) {
				Message $= NameCode$Repl(Repl(Repl(EntryText$" ", "%playername%", NameCode$SortedScores[i].PlayerName), "%damage%", NumberCode$ProcessNumber(SortedScores[i].DamageDealt)$NameCode), "%percentage%", NumberCode$(Float(SortedScores[i].DamageDealt) / Float(TotalDamage)) * 100$"%"$NameCode);
				if (i % 2 != 0) {
					SendPatriarchMessage(C, (i / 2) + 1, Left(Message, Len(Message) - 1));
					Message = "";
				}
			}
			if (i % 2 != 0) {
				SendPatriarchMessage(C, (i / 2) + 1, Left(Message, Len(Message) - 1));
				Message = "";
			}
		}
	}
}

function SendPatriarchMessage(controller C, int Index, string Message) {
	if (bProgressMessage)
		PlayerController(C).SetProgressMessage(Index, Message, TitleColour);
	if (bBroadcastMessage) {
		if (C.PlayerReplicationInfo.PlayerName ~= "WebAdmin" && C.PlayerReplicationInfo.PlayerID == 0)
			Message = Repl(Repl(Repl(Message, NameCode, ""), NumberCode, ""), TitleCode, "");
		PlayerController(C).TeamMessage(None, Message, 'PatriarchScoreboard');
	}
}

function string ProcessNumber(int IntNumber) {
	if (BNumberDisplay == 0)
		return String(IntNumber);
	else if (BNumberDisplay == 1)
		return AddThousandsSeparators(IntNumber);
	else
		return AddSuffix(IntNumber);
}

function string AddThousandsSeparators(int IntNumber) {
	local string StringNumber, Result;
	local int Length;
	StringNumber = String(IntNumber);
	for (Length = Len(StringNumber); Length > 0; Length = Len(StringNumber)) {
		if (Length > 3) {
			Result = ThousandsSeparator$Right(StringNumber, 3)$Result;
			StringNumber = Left(StringNumber, Length - 3);
		}
		else
			break;
	}
	return StringNumber$Result;
}

// Credits to Essence
function string AddSuffix(int N)
{
	local string Z;
	local float F;
	F=float(N);
	if(F>=1000.f && F<1000000.f) Z=SmoothFloatToString(F/1000)$"."$SmoothFloatToString((F%1000)/100)$"K";
	else if(F>=1000000.f) Z=SmoothFloatToString(F/1000000)$"."$SmoothFloatToString((F%1000000)/100000)$"M";
	else Z=SmoothFloatToString(F);
	Return Z;
}
function string SmoothFloatToString(float FValue)
{
	local string Result, SValue;
	local int i;
	SValue=string(FValue);
	i=InStr(SValue,".");
	Result=Left(SValue,i);
	Return Result;
}

function UpdatePatriarchScoreboardEntry(string PlayerName, int Damage) {
	local int i;
	for (i = 0; i < PatriarchScoreboardEntries.Length; ++i) {
		if (PatriarchScoreboardEntries[i].PlayerName == PlayerName) {
			PatriarchScoreboardEntries[i].DamageDealt += Damage;
			return;
		}
	}
	PatriarchScoreboardEntries.Insert(0, 1);
	PatriarchScoreboardEntries[0].PlayerName = PlayerName;
	PatriarchScoreboardEntries[0].DamageDealt = Damage;
}

function ClearProgressMessages() {
	local controller C;
	for (C = Level.ControllerList; C != None; C = C.nextController) {
		if (C.IsA('PlayerController'))
			PlayerController(C).ClearProgressMessages();
	}
}

function PostBeginPlay() {
	local GameRules GR;
	Super.PostBeginPlay();
	GR = spawn(class'PatriarchScoreboardGameRules');
	PatriarchScoreboardGameRules(GR).ParentMutator = Self;
	if (Level.Game.GameRulesModifiers == None)
		Level.Game.GameRulesModifiers = GR;
	else Level.Game.GameRulesModifiers.AddGameRules(GR);
	NameCode = class'Engine.GameInfo'.static.MakeColorCode(NameColour);
	NumberCode = class'Engine.GameInfo'.static.MakeColorCode(NumberColour);
	TitleCode = class'Engine.GameInfo'.static.MakeColorCode(TitleColour);
}

defaultproperties {
	BOnBossKill=1
	BOnMatchOver=2
	BNumberDisplay=1
	ThousandsSeparator=","
	TitleText="%totaldamage% damage dealt to Patriarch:"
	EntryText="%playername% %damage% (%percentage%)"
	NameColour=(B=255,G=255,R=255,A=255)
	NumberColour=(B=0,G=0,R=255,A=255)
	TitleColour=(B=255,G=255,R=255,A=255)
	GroupName="KF-PatriarchScoreboard"
	FriendlyName="Patriarch Scoreboard"
	Description="This mutator displays how much damage everyone dealt to the Patriarch at the end of the round."
}
