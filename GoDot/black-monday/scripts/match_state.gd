class_name MatchState
extends RefCounted

const SAVE_SCHEMA_VERSION: int = 1

var prices: Dictionary = {}
var players: Array[Dictionary] = []
var event_history: Array[Dictionary] = []
var random: RandomNumberGenerator = RandomNumberGenerator.new()
var phase: String = "setup"
var active_player: int = 0
var market_rolls_per_player: int = 5
var trade_windows_total: int = 8
var trade_windows_completed: int = 0
var market_rolls_completed: int = 0
var market_rolls_total: int = 0


func start(player_names: Array[String], rolls_per_player: int = 5, trade_windows: int = 8, seed_value: int = 0) -> Dictionary:
	if player_names.size() < 2 or player_names.size() > 8:
		return {"ok": false, "message": "A match needs 2 to 8 players."}
	if rolls_per_player < 1 or rolls_per_player > 50 or trade_windows < 1 or trade_windows > 50:
		return {"ok": false, "message": "Choose between 1 and 50 rolls per player and trade windows."}
	players.clear()
	event_history.clear()
	prices = MarketRules.new_prices()
	for player_name in player_names:
		var clean_name: String = player_name.strip_edges()
		if clean_name.is_empty():
			return {"ok": false, "message": "Every player needs a name."}
		players.append({"name": clean_name, "cash_cents": MarketRules.STARTING_CASH_CENTS,
			"shares": MarketRules.new_portfolio()})
	if seed_value == 0:
		random.randomize()
	else:
		random.seed = seed_value
	phase = "trading"
	active_player = 0
	market_rolls_per_player = rolls_per_player
	trade_windows_total = trade_windows
	trade_windows_completed = 0
	market_rolls_completed = 0
	market_rolls_total = players.size() * rolls_per_player
	return {"ok": true}


func create_random_event() -> Dictionary:
	var directions: Array[String] = [MarketRules.DIRECTION_UP, MarketRules.DIRECTION_DOWN, MarketRules.DIRECTION_DIVIDEND]
	return {"asset": MarketRules.ASSETS[random.randi_range(0, MarketRules.ASSETS.size() - 1)],
		"direction": directions[random.randi_range(0, directions.size() - 1)],
		"amount_cents": MarketRules.PRICE_STEPS_CENTS[random.randi_range(0, MarketRules.PRICE_STEPS_CENTS.size() - 1)]}


func roll_market_event(event: Dictionary = {}) -> Dictionary:
	if phase != "market":
		return {"ok": false, "message": "The market is not rolling right now."}
	var resolved_event: Dictionary = event if not event.is_empty() else create_random_event()
	var result: Dictionary = MarketRules.resolve_market_event(prices, players, resolved_event)
	if bool(result.get("ok", false)):
		event_history.append(result.duplicate(true))
		market_rolls_completed += 1
		if market_rolls_completed >= market_rolls_total:
			if trade_windows_completed >= trade_windows_total:
				phase = "complete"
			else:
				phase = "trading"
				active_player = 0
		else:
			active_player = market_rolls_completed % players.size()
	return result


func buy(player_index: int, asset: String, quantity: int) -> Dictionary:
	if phase != "trading":
		return {"ok": false, "message": "Trading is not open."}
	if not _valid_player(player_index):
		return {"ok": false, "message": "Invalid player."}
	return MarketRules.buy_shares(players[player_index], prices, asset, quantity)


func sell(player_index: int, asset: String, quantity: int) -> Dictionary:
	if phase != "trading":
		return {"ok": false, "message": "Trading is not open."}
	if not _valid_player(player_index):
		return {"ok": false, "message": "Invalid player."}
	return MarketRules.sell_shares(players[player_index], prices, asset, quantity)


func standings() -> Array[Dictionary]:
	var ranked: Array[Dictionary] = []
	for index in range(players.size()):
		ranked.append({"player_index": index, "name": players[index]["name"],
			"net_worth_cents": MarketRules.net_worth_cents(players[index], prices)})
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["net_worth_cents"]) > int(b["net_worth_cents"])
	)
	return ranked


func finish_trade_turn() -> Dictionary:
	if phase != "trading":
		return {"ok": false, "message": "There is no trading turn to finish."}
	if active_player < players.size() - 1:
		active_player += 1
		return {"ok": true, "message": "Trade turn passed to %s." % players[active_player]["name"]}
	trade_windows_completed += 1
	market_rolls_completed = 0
	phase = "market"
	active_player = 0
	return {"ok": true, "message": "Trading is complete. The market is open for %d rolls." % market_rolls_total}


func to_save_data() -> Dictionary:
	return {
		"schema_version": SAVE_SCHEMA_VERSION,
		"prices": prices.duplicate(true),
		"players": players.duplicate(true),
		"event_history": event_history.duplicate(true),
		"phase": phase,
		"active_player": active_player,
		"market_rolls_per_player": market_rolls_per_player,
		"trade_windows_total": trade_windows_total,
		"trade_windows_completed": trade_windows_completed,
		"market_rolls_completed": market_rolls_completed,
		"market_rolls_total": market_rolls_total,
		"random_state": random.state,
	}


func restore_save_data(data: Dictionary) -> Dictionary:
	if int(data.get("schema_version", -1)) != SAVE_SCHEMA_VERSION:
		return {"ok": false, "message": "This save uses an unsupported version."}
	var saved_players: Variant = data.get("players", null)
	var saved_prices: Variant = data.get("prices", null)
	var saved_history: Variant = data.get("event_history", null)
	if not saved_players is Array or not saved_prices is Dictionary or not saved_history is Array:
		return {"ok": false, "message": "The save file is missing match data."}
	if saved_players.size() < 2 or saved_players.size() > 8:
		return {"ok": false, "message": "The save has an invalid player count."}
	for asset in MarketRules.ASSETS:
		if not saved_prices.has(asset) or int(saved_prices[asset]) < 0:
			return {"ok": false, "message": "The save has an invalid market price."}
	for player in saved_players:
		if not player is Dictionary or not player.has("name") or not player.has("cash_cents") or not player.has("shares"):
			return {"ok": false, "message": "The save has invalid player data."}
		if not player["shares"] is Dictionary or int(player["cash_cents"]) < 0:
			return {"ok": false, "message": "The save has invalid player holdings."}
		for asset in MarketRules.ASSETS:
			if not player["shares"].has(asset) or int(player["shares"][asset]) < 0:
				return {"ok": false, "message": "The save has invalid share counts."}
	var saved_phase: String = str(data.get("phase", ""))
	var saved_active_player: int = int(data.get("active_player", -1))
	var saved_trade_windows: int = int(data.get("trade_windows_total", 0))
	var saved_trade_completed: int = int(data.get("trade_windows_completed", -1))
	var saved_rolls_per_player: int = int(data.get("market_rolls_per_player", 0))
	var saved_rolls_completed: int = int(data.get("market_rolls_completed", -1))
	var saved_rolls_total: int = int(data.get("market_rolls_total", 0))
	if saved_phase not in ["trading", "market", "complete"]:
		return {"ok": false, "message": "The save has an invalid match phase."}
	if saved_active_player < 0 or saved_active_player >= saved_players.size():
		return {"ok": false, "message": "The save has an invalid active player."}
	if saved_trade_windows < 1 or saved_trade_windows > 50 or saved_trade_completed < 0 or saved_trade_completed > saved_trade_windows:
		return {"ok": false, "message": "The save has invalid trading progress."}
	if saved_rolls_per_player < 1 or saved_rolls_per_player > 50 or saved_rolls_total != saved_rolls_per_player * saved_players.size():
		return {"ok": false, "message": "The save has invalid market progress."}
	if saved_rolls_completed < 0 or saved_rolls_completed > saved_rolls_total:
		return {"ok": false, "message": "The save has invalid market progress."}

	prices = saved_prices.duplicate(true)
	players.clear()
	for player in saved_players:
		players.append(player.duplicate(true))
	event_history.clear()
	for event in saved_history:
		if event is Dictionary:
			event_history.append(event.duplicate(true))
	phase = saved_phase
	active_player = saved_active_player
	market_rolls_per_player = saved_rolls_per_player
	trade_windows_total = saved_trade_windows
	trade_windows_completed = saved_trade_completed
	market_rolls_completed = saved_rolls_completed
	market_rolls_total = saved_rolls_total
	if data.has("random_state"):
		random.state = int(data["random_state"])
	else:
		random.randomize()
	return {"ok": true}


func _valid_player(player_index: int) -> bool:
	return player_index >= 0 and player_index < players.size()
