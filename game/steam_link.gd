class_name SteamLink
extends Node
## Finding each other through Steam: a lobby, invitations and the connection itself, with no addresses or router settings.
## Does nothing when the GodotSteam plugin or Steam itself isn't there. Every call goes through names, so the game still loads without the plugin.

const FRIENDS_ONLY := 1  # LOBBY_TYPE_FRIENDS_ONLY
const REAL_FRIENDS := 4  # FRIEND_FLAG_IMMEDIATE

var net: Net
var api: Object
var online := false
var problem := "The Steam plugin is not installed"
var lobby := 0
var lobby_type := FRIENDS_ONLY
var _app := 0
var _wants := ""  # host or join, while Steam is answering


func _ready() -> void:
	if not Engine.has_singleton("Steam") or DisplayServer.get_name() == "headless" or "--no-steam" in OS.get_cmdline_user_args():
		return
	api = Engine.get_singleton("Steam")
	_app = int(GameData.controls.steam_app)
	var answer: Dictionary = api.call("steamInitEx", _app, false)
	online = int(answer.get("status", 1)) == 0
	if not online:
		problem = "Steam isn't running, or you aren't signed in"
		return
	problem = ""
	api.connect("lobby_created", _on_created)
	api.connect("lobby_joined", _on_joined)
	api.connect("join_requested", func(id: int, _friend: int) -> void: join(id))
	# Accepting an invitation while the game is closed starts it with this.
	var args := OS.get_cmdline_args()
	var at := args.find("+connect_lobby")
	if at >= 0 and at + 1 < args.size():
		join.call_deferred(int(args[at + 1]))


func _process(_delta: float) -> void:
	if online:
		api.call("run_callbacks")


## Friends who are online, those with an open game first: {id, name, lobby}.
func friends() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not online:
		return out
	for i in int(api.call("getFriendCount", REAL_FRIENDS)):
		var id: int = api.call("getFriendByIndex", i, REAL_FRIENDS)
		if int(api.call("getFriendPersonaState", id)) == 0:
			continue
		var game: Dictionary = api.call("getFriendGamePlayed", id)
		out.append({"id": id, "name": str(api.call("getFriendPersonaName", id)), "lobby": int(str(game.get("lobby", 0))) if int(game.get("id", 0)) == _app else 0})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name.naturalnocasecmp_to(b.name) < 0 if (a.lobby != 0) == (b.lobby != 0) else a.lobby != 0)
	return out


func host() -> void:
	if online and _wants == "" and net.mode == Net.Mode.ALONE:
		_wants = "host"
		api.call("createLobby", lobby_type, World.MOST_PLAYERS)


func invite(friend: int) -> void:
	if lobby:
		api.call("inviteUserToLobby", lobby, friend)
		net.say("Invitation sent")


## From an invitation or the friends list. Without a character yet, it waits until you have picked one.
func join(id: int) -> void:
	if net.main.sim == null:
		net.main.pending_lobby = id
		return
	if net.mode == Net.Mode.GUEST or net.is_joining():
		net.say("Leave the game you are in first")
		return
	if net.mode == Net.Mode.HOST:
		net.close()
	_wants = "join"
	api.call("joinLobby", id)


func leave_lobby() -> void:
	if online and lobby:
		api.call("leaveLobby", lobby)
	lobby = 0
	_wants = ""


func _peer() -> MultiplayerPeer:
	return ClassDB.instantiate("SteamMultiplayerPeer") if ClassDB.class_exists("SteamMultiplayerPeer") else null


func _on_created(result: int, id: int) -> void:
	if _wants != "host":
		return
	_wants = ""
	var peer := _peer()
	if result != 1 or peer == null or int(peer.call("create_host", 0)) != OK:
		net.say("Steam couldn't open your game")
		return
	lobby = id
	if not net.host(peer):
		leave_lobby()


func _on_joined(id: int, _permissions: int, _locked: bool, response: int) -> void:
	if _wants != "join":
		return
	_wants = ""
	if response != 1:
		net.say("That game is full or closed")
		return
	lobby = id
	var peer := _peer()
	if peer == null or int(peer.call("create_client", int(api.call("getLobbyOwner", id)), 0)) != OK:
		net.say("Steam couldn't connect you")
		leave_lobby()
		return
	net.join_with(peer)
