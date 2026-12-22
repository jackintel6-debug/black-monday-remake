extends SceneTree

const Rules = preload("res://scripts/market_rules.gd")
const MatchStateType = preload("res://scripts/match_state.gd")

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	_test_fixed_cent_moves()
	_test_dividends()
	_test_split_and_crash()
	_test_trading()
	_test_turn_flow()
	_test_save_restore()
	_test_invalid_saves()
	_test_randomized_matches()
	print("Scenario checks: %d passed, %d failed." % [checks - failures, failures])
	quit(1 if failures > 0 else 0)


func _test_fixed_cent_moves() -> void:
	var prices: Dictionary = Rules.new_prices()
	var players: Array[Dictionary] = _players()
	var up: Dictionary = Rules.resolve_market_event(prices, players, _event("Gold", "up", 15))
	_expect(bool(up["ok"]) and int(prices["Gold"]) == 115, "up event adds fixed cents")
	var down: Dictionary = Rules.resolve_market_event(prices, players, _event("Gold", "down", 20))
	_expect(bool(down["ok"]) and int(prices["Gold"]) == 95, "down event subtracts fixed cents")
	var invalid: Dictionary = Rules.resolve_market_event(prices, players, _event("Gold", "up", 7))
	_expect(not bool(invalid["ok"]) and int(prices["Gold"]) == 95, "invalid event amount is rejected without changing price")


func _test_dividends() -> void:
	var players: Array[Dictionary] = _players()
	players[0]["shares"]["Gold"] = 3
	players[1]["shares"]["Gold"] = 2
	var prices: Dictionary = Rules.new_prices()
	var result: Dictionary = Rules.resolve_market_event(prices, players, _event("Gold", "dividend", 15))
	_expect(bool(result["ok"]), "dividend event resolves")
	_expect(int(players[0]["cash_cents"]) == 2_500_045 and int(players[1]["cash_cents"]) == 2_500_030,
		"dividend pays amount times shares to every player")
	prices["Gold"] = 95
	var below_threshold: Dictionary = Rules.resolve_market_event(prices, players, _event("Gold", "dividend", 25))
	_expect(bool(below_threshold["ok"]) and int(players[0]["cash_cents"]) == 2_500_045,
		"dividend below one dollar pays nothing")


func _test_split_and_crash() -> void:
	var players: Array[Dictionary] = _players()
	players[0]["shares"]["Gold"] = 3
	players[1]["shares"]["Gold"] = 1
	var prices: Dictionary = Rules.new_prices()
	prices["Gold"] = 195
	var split: Dictionary = Rules.resolve_market_event(prices, players, _event("Gold", "up", 5))
	_expect(str(split["outcome"]) == "split" and int(prices["Gold"]) == 100, "two dollar threshold resets price after split")
	_expect(int(players[0]["shares"]["Gold"]) == 6 and int(players[1]["shares"]["Gold"]) == 2,
		"split doubles every player's holdings")
	prices["Gold"] = 5
	var crash: Dictionary = Rules.resolve_market_event(prices, players, _event("Gold", "down", 5))
	_expect(str(crash["outcome"]) == "crash" and int(prices["Gold"]) == 100, "zero price threshold resets after crash")
	_expect(int(players[0]["shares"]["Gold"]) == 0 and int(players[1]["shares"]["Gold"]) == 0,
		"crash clears every player's holdings")


func _test_trading() -> void:
	var state: MatchState = _new_match(2, 1, 1)
	var player: Dictionary = state.players[0]
	var original_cash: int = int(player["cash_cents"])
	var purchase: Dictionary = state.buy(0, "Gold", 3)
	_expect(bool(purchase["ok"]) and int(player["cash_cents"]) == original_cash - 300 and int(player["shares"]["Gold"]) == 3,
		"buy uses current whole-share price")
	var sale: Dictionary = state.sell(0, "Gold", 1)
	_expect(bool(sale["ok"]) and int(player["cash_cents"]) == original_cash - 200 and int(player["shares"]["Gold"]) == 2,
		"sell returns current whole-share price")
	var oversale: Dictionary = state.sell(0, "Gold", 3)
	_expect(not bool(oversale["ok"]) and int(player["shares"]["Gold"]) == 2, "overselling is rejected")
	var unaffordable: Dictionary = Rules.buy_shares(player, state.prices, "Gold", 99999999)
	_expect(not bool(unaffordable["ok"]) and int(player["shares"]["Gold"]) == 2, "unaffordable buy is rejected")
	_expect(Rules.net_worth_cents(player, state.prices) == original_cash, "net worth includes cash and current share value")
	player["cash_cents"] = int(player["cash_cents"]) + 50
	_expect(int(state.standings()[0]["player_index"]) == 0, "standings rank the higher net worth first")
	state.finish_trade_turn()
	state.finish_trade_turn()
	_expect(not bool(state.buy(0, "Gold", 1)["ok"]) and not bool(state.sell(0, "Gold", 1)["ok"]),
		"trades are rejected during the market phase")


func _test_turn_flow() -> void:
	var final_window: MatchState = _new_match(2, 1, 1)
	_expect(bool(final_window.finish_trade_turn()["ok"]) and final_window.active_player == 1, "trade turn passes to next player")
	final_window.finish_trade_turn()
	_expect(final_window.phase == "market" and final_window.trade_windows_completed == 1, "all trades open the market phase")
	final_window.roll_market_event(_event("Gold", "up", 5))
	_expect(final_window.phase == "market" and final_window.active_player == 1, "market batch advances through each player")
	final_window.roll_market_event(_event("Gold", "down", 5))
	_expect(final_window.phase == "complete" and final_window.trade_windows_completed == 1,
		"final market batch runs after the final trading window")
	var next_window: MatchState = _new_match(2, 1, 2)
	next_window.finish_trade_turn()
	next_window.finish_trade_turn()
	next_window.roll_market_event(_event("Gold", "up", 5))
	next_window.roll_market_event(_event("Gold", "down", 5))
	_expect(next_window.phase == "trading" and next_window.active_player == 0 and next_window.trade_windows_completed == 1,
		"nonfinal market batch returns to first player's trading turn")


func _test_save_restore() -> void:
	var state: MatchState = _new_match(2, 1, 2)
	state.buy(0, "Petroleum", 4)
	state.finish_trade_turn()
	state.finish_trade_turn()
	state.roll_market_event(_event("Petroleum", "up", 10))
	var saved: Dictionary = state.to_save_data()
	var restored: MatchState = MatchStateType.new()
	var result: Dictionary = restored.restore_save_data(saved)
	_expect(bool(result["ok"]), "valid save data restores")
	_expect(restored.to_save_data() == saved, "save restores exact phase, holdings, prices, history, and progress")
	_expect(restored.create_random_event() == state.create_random_event(), "save restores random generator state")
	var bad_version: Dictionary = saved.duplicate(true)
	bad_version["schema_version"] = 999
	_expect(not bool(MatchStateType.new().restore_save_data(bad_version)["ok"]), "unsupported save version is rejected")


func _test_invalid_saves() -> void:
	var valid_state: MatchState = _new_match(2, 1, 2)
	var base: Dictionary = valid_state.to_save_data()
	var missing_price: Dictionary = base.duplicate(true)
	missing_price["prices"].erase("Petroleum")
	_expect(not bool(MatchStateType.new().restore_save_data(missing_price)["ok"]), "save missing an asset price is rejected")
	var invalid_cash: Dictionary = base.duplicate(true)
	invalid_cash["players"][0]["cash_cents"] = -1
	_expect(not bool(MatchStateType.new().restore_save_data(invalid_cash)["ok"]), "save with negative cash is rejected")
	var invalid_shares: Dictionary = base.duplicate(true)
	invalid_shares["players"][0]["shares"]["Gold"] = -1
	_expect(not bool(MatchStateType.new().restore_save_data(invalid_shares)["ok"]), "save with negative shares is rejected")
	var invalid_phase: Dictionary = base.duplicate(true)
	invalid_phase["phase"] = "unknown"
	_expect(not bool(MatchStateType.new().restore_save_data(invalid_phase)["ok"]), "save with unknown phase is rejected")
	var invalid_player: Dictionary = base.duplicate(true)
	invalid_player["active_player"] = 8
	_expect(not bool(MatchStateType.new().restore_save_data(invalid_player)["ok"]), "save with invalid active player is rejected")
	var invalid_progress: Dictionary = base.duplicate(true)
	invalid_progress["market_rolls_total"] = 999
	_expect(not bool(MatchStateType.new().restore_save_data(invalid_progress)["ok"]), "save with inconsistent roll total is rejected")


func _test_randomized_matches() -> void:
	for seed_value in range(1, 101):
		var player_count: int = 2 + seed_value % 7
		var rolls_per_player: int = 1 + seed_value % 4
		var trade_windows: int = 1 + seed_value % 4
		var names: Array[String] = []
		for player_index in range(player_count):
			names.append("Seed %d Player %d" % [seed_value, player_index + 1])
		var state: MatchState = MatchStateType.new()
		var started: Dictionary = state.start(names, rolls_per_player, trade_windows, 50_000 + seed_value)
		var valid: bool = bool(started["ok"])
		var steps: int = 0
		while valid and state.phase != "complete" and steps < 2000:
			steps += 1
			if state.phase == "trading":
				for _player_index in range(player_count):
					if not bool(state.finish_trade_turn().get("ok", false)):
						valid = false
						break
			elif state.phase == "market":
				var result: Dictionary = state.roll_market_event()
				if not bool(result.get("ok", false)):
					valid = false
					break
				for asset in Rules.ASSETS:
					var price: int = int(state.prices[asset])
					if price < 5 or price >= Rules.SPLIT_THRESHOLD_CENTS:
						valid = false
				for player in state.players:
					if int(player["cash_cents"]) < 0:
						valid = false
					for asset in Rules.ASSETS:
						if int(player["shares"][asset]) < 0:
							valid = false
			else:
				valid = false
		var expected_events: int = player_count * rolls_per_player * trade_windows
		var ranked: Array[Dictionary] = state.standings()
		var rankings_ordered: bool = true
		for rank_index in range(1, ranked.size()):
			if int(ranked[rank_index - 1]["net_worth_cents"]) < int(ranked[rank_index]["net_worth_cents"]):
				rankings_ordered = false
		_expect(valid and state.phase == "complete" and state.event_history.size() == expected_events,
			"seed %d completes with legal prices, holdings, and event count" % seed_value)
		_expect(rankings_ordered, "seed %d standings are ordered by net worth" % seed_value)


func _new_match(player_count: int, rolls_per_player: int, trade_windows: int) -> MatchState:
	var names: Array[String] = []
	for index in range(player_count):
		names.append("Player %d" % (index + 1))
	var state: MatchState = MatchStateType.new()
	var result: Dictionary = state.start(names, rolls_per_player, trade_windows, 2026)
	_expect(bool(result["ok"]), "match setup accepts a valid configuration")
	return state


func _players() -> Array[Dictionary]:
	var players: Array[Dictionary] = []
	for index in range(2):
		players.append({"name": "Player %d" % (index + 1), "cash_cents": Rules.STARTING_CASH_CENTS,
			"shares": Rules.new_portfolio()})
	return players


func _event(asset: String, direction: String, amount_cents: int) -> Dictionary:
	return {"asset": asset, "direction": direction, "amount_cents": amount_cents}


func _expect(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("PASS: %s" % description)
	else:
		failures += 1
		push_error("FAIL: %s" % description)
