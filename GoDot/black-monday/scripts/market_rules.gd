class_name MarketRules
extends RefCounted

const ASSETS: Array[String] = ["Gold", "Commodities", "Industry", "Real Estate", "Transportation", "Petroleum"]
const PRICE_STEPS_CENTS: Array[int] = [5, 10, 15, 20, 25]
const STARTING_PRICE_CENTS: int = 100
const STARTING_CASH_CENTS: int = 2_500_000
const SPLIT_THRESHOLD_CENTS: int = 200
const CRASH_THRESHOLD_CENTS: int = 0
const DIRECTION_UP: String = "up"
const DIRECTION_DOWN: String = "down"
const DIRECTION_DIVIDEND: String = "dividend"


static func new_prices() -> Dictionary:
	var prices: Dictionary = {}
	for asset in ASSETS:
		prices[asset] = STARTING_PRICE_CENTS
	return prices


static func new_portfolio() -> Dictionary:
	var shares: Dictionary = {}
	for asset in ASSETS:
		shares[asset] = 0
	return shares


static func resolve_market_event(prices: Dictionary, players: Array[Dictionary], event: Dictionary) -> Dictionary:
	var asset: String = str(event.get("asset", ""))
	var direction: String = str(event.get("direction", ""))
	var amount_cents: int = int(event.get("amount_cents", 0))
	if not ASSETS.has(asset) or direction not in [DIRECTION_UP, DIRECTION_DOWN, DIRECTION_DIVIDEND]:
		return {"ok": false, "message": "Invalid market event."}
	if amount_cents not in PRICE_STEPS_CENTS:
		return {"ok": false, "message": "Invalid market amount."}

	var old_price: int = int(prices[asset])
	var new_price: int = old_price
	var detail: String = ""
	if direction == DIRECTION_UP:
		new_price += amount_cents
		prices[asset] = new_price
		detail = "%s rose by %d cents." % [asset, amount_cents]
	elif direction == DIRECTION_DOWN:
		new_price -= amount_cents
		prices[asset] = new_price
		detail = "%s fell by %d cents." % [asset, amount_cents]
	else:
		if old_price >= STARTING_PRICE_CENTS:
			for player in players:
				var shares: int = int(player["shares"].get(asset, 0))
				player["cash_cents"] = int(player["cash_cents"]) + shares * amount_cents
			detail = "%s paid %d cents per share in dividends." % [asset, amount_cents]
		else:
			detail = "%s paid no dividend because its price is below $1.00." % asset

	var outcome: String = ""
	if new_price >= SPLIT_THRESHOLD_CENTS:
		for player in players:
			player["shares"][asset] = int(player["shares"].get(asset, 0)) * 2
		prices[asset] = STARTING_PRICE_CENTS
		outcome = "split"
		detail += " It split; shares doubled and the price reset to $1.00."
	elif new_price <= CRASH_THRESHOLD_CENTS:
		for player in players:
			player["shares"][asset] = 0
		prices[asset] = STARTING_PRICE_CENTS
		outcome = "crash"
		detail += " It crashed; holdings were lost and the price reset to $1.00."

	return {"ok": true, "asset": asset, "direction": direction, "amount_cents": amount_cents,
		"old_price_cents": old_price, "new_price_cents": int(prices[asset]), "outcome": outcome, "message": detail}


static func buy_shares(player: Dictionary, prices: Dictionary, asset: String, quantity: int) -> Dictionary:
	if not ASSETS.has(asset) or quantity <= 0:
		return {"ok": false, "message": "Choose a valid asset and a positive whole-share quantity."}
	var cost_cents: int = int(prices[asset]) * quantity
	if cost_cents > int(player["cash_cents"]):
		return {"ok": false, "message": "Not enough cash for that purchase."}
	player["cash_cents"] = int(player["cash_cents"]) - cost_cents
	player["shares"][asset] = int(player["shares"].get(asset, 0)) + quantity
	return {"ok": true, "cost_cents": cost_cents}


static func sell_shares(player: Dictionary, prices: Dictionary, asset: String, quantity: int) -> Dictionary:
	if not ASSETS.has(asset) or quantity <= 0:
		return {"ok": false, "message": "Choose a valid asset and a positive whole-share quantity."}
	var owned: int = int(player["shares"].get(asset, 0))
	if quantity > owned:
		return {"ok": false, "message": "Not enough shares for that sale."}
	var proceeds_cents: int = int(prices[asset]) * quantity
	player["cash_cents"] = int(player["cash_cents"]) + proceeds_cents
	player["shares"][asset] = owned - quantity
	return {"ok": true, "proceeds_cents": proceeds_cents}


static func net_worth_cents(player: Dictionary, prices: Dictionary) -> int:
	var worth: int = int(player["cash_cents"])
	for asset in ASSETS:
		worth += int(player["shares"].get(asset, 0)) * int(prices[asset])
	return worth
