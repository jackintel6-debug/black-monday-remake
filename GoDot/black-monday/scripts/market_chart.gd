class_name MarketChart
extends Control

const MarketRulesType = preload("res://scripts/market_rules.gd")
const TEXT_COLOR: Color = Color("f4f1e8")
const MUTED_COLOR: Color = Color("9fb2b9")
const SERIES_COLORS: Array[Color] = [
	Color("f2bd55"), Color("45d483"), Color("62b7e8"),
	Color("c58df2"), Color("ff8c68"), Color("f078a8")
]

var event_history: Array[Dictionary] = []
var text_scale: float = 1.0


func set_text_scale(value: float) -> void:
	text_scale = value
	queue_redraw()


func set_event_history(value: Array[Dictionary]) -> void:
	event_history = value.duplicate(true)
	queue_redraw()


func _draw() -> void:
	var width: float = size.x
	var height: float = size.y
	if width < 300.0 or height < 80.0:
		return
	var font: Font = ThemeDB.fallback_font
	var left: float = 134.0
	var right: float = width - 94.0
	var top: float = 7.0
	var row_height: float = (height - 14.0) / MarketRulesType.ASSETS.size()
	var snapshots: Array[Dictionary] = _build_snapshots()
	var point_count: int = snapshots.size()
	for index in range(MarketRulesType.ASSETS.size()):
		var asset: String = MarketRulesType.ASSETS[index]
		var row_top: float = top + index * row_height
		var center_y: float = row_top + row_height * 0.5
		var label_y: float = center_y + 4.0
		var color: Color = SERIES_COLORS[index]
		draw_string(font, Vector2(2.0, label_y), asset, HORIZONTAL_ALIGNMENT_LEFT, left - 10.0, roundi(12.0 * text_scale), color)
		var prices: Array[float] = []
		var minimum_price: float = INF
		var maximum_price: float = -INF
		for snapshot in snapshots:
			var price: float = float(snapshot[asset])
			prices.append(price)
			minimum_price = minf(minimum_price, price)
			maximum_price = maxf(maximum_price, price)
		var range_cents: float = maximum_price - minimum_price
		if range_cents < 20.0:
			var midpoint: float = (maximum_price + minimum_price) * 0.5
			minimum_price = midpoint - 10.0
			maximum_price = midpoint + 10.0
		else:
			var padding: float = range_cents * 0.12
			minimum_price -= padding
			maximum_price += padding
		var points := PackedVector2Array()
		for point_index in range(point_count):
			var x: float = left if point_count == 1 else lerp(left, right, float(point_index) / float(point_count - 1))
			var normalized_price: float = clampf((prices[point_index] - minimum_price) / (maximum_price - minimum_price), 0.0, 1.0)
			var y: float = row_top + row_height - 4.0 - normalized_price * (row_height - 8.0)
			points.append(Vector2(x, y))
		if points.size() > 1:
			draw_polyline(points, color, 2.0, true)
		elif points.size() == 1:
			draw_circle(points[0], 3.0, color)
		var current_price: int = int(snapshots[point_count - 1][asset])
		draw_string(font, Vector2(right + 10.0, label_y), _money(current_price), HORIZONTAL_ALIGNMENT_LEFT, 84.0, roundi(12.0 * text_scale), TEXT_COLOR)
	if point_count > 1:
		draw_string(font, Vector2(left, height - 1.0), "START", HORIZONTAL_ALIGNMENT_LEFT, 50.0, roundi(10.0 * text_scale), MUTED_COLOR)
		draw_string(font, Vector2(right, height - 1.0), "LATEST", HORIZONTAL_ALIGNMENT_RIGHT, 60.0, roundi(10.0 * text_scale), MUTED_COLOR)


func _build_snapshots() -> Array[Dictionary]:
	var snapshots: Array[Dictionary] = [MarketRulesType.new_prices()]
	var current: Dictionary = MarketRulesType.new_prices()
	for event in event_history:
		var asset: String = str(event.get("asset", ""))
		if MarketRulesType.ASSETS.has(asset) and event.has("new_price_cents"):
			current[asset] = int(event["new_price_cents"])
			snapshots.append(current.duplicate(true))
	return snapshots


func _money(cents: int) -> String:
	return "$%d.%02d" % [int(cents / 100.0), cents % 100]
