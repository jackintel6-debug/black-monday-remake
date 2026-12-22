extends Control

const MatchStateType = preload("res://scripts/match_state.gd")
const MarketChartType = preload("res://scripts/market_chart.gd")
const SAVE_PATH: String = "user://black_monday_save.json"

const BG: Color = Color("101820")
const PANEL: Color = Color("1b2932")
const PANEL_HI: Color = Color("263944")
const TEXT: Color = Color("f4f1e8")
const MUTED: Color = Color("9fb2b9")
const GREEN: Color = Color("45d483")
const RED: Color = Color("ff6b64")
const GOLD: Color = Color("f2bd55")

var game: MatchState
var setup_count: SpinBox
var setup_rolls: SpinBox
var setup_windows: SpinBox
var names_box: VBoxContainer
var setup_notice: Label
var name_fields: Array[LineEdit] = []
var selected_asset: String = "Gold"
var trade_quantity: int = 1
var notice: String = ""
var rules_dialog: AcceptDialog
var handoff_pending: bool = false
var market_chart: MarketChart
var narrow_layout_active: bool = false


func _ready() -> void:
	get_window().size_changed.connect(_on_window_size_changed)
	rules_dialog = AcceptDialog.new()
	rules_dialog.title = "HOW TO PLAY"
	rules_dialog.dialog_text = "Each trading window lets every player buy or sell whole shares at current prices.\nAfter everyone trades, each player takes the configured number of market rolls.\n\nA market roll selects an asset, a fixed move of 5, 10, 15, 20, or 25 cents,\nand Up, Down, or Dividend. Dividends pay that amount per share when the asset\nis priced at $1.00 or more.\n\nAt $2.00 or above, shares double and the price resets to $1.00. At $0.00 or\nbelow, shares are lost and the price resets to $1.00. The final market batch\nhappens after the last trading window. Highest net worth wins."
	add_child(rules_dialog)
	_build_setup()


func _build_setup() -> void:
	game = null
	handoff_pending = false
	_clear()
	var page := _page()
	var brand_row := HBoxContainer.new()
	brand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	brand_row.add_theme_constant_override("separation", 14)
	page.add_child(brand_row)
	brand_row.add_child(_brand_mark(62))
	var brand_copy := VBoxContainer.new()
	brand_copy.add_theme_constant_override("separation", 2)
	brand_row.add_child(brand_copy)
	var title := _label("BLACK MONDAY", 34, TEXT)
	brand_copy.add_child(title)
	var subtitle := _label("THE MARKET MOVES. MAKE YOUR CALL.", 13, GOLD)
	brand_copy.add_child(subtitle)
	page.add_child(_spacer(24))
	var card := _card(page)
	var settings := VBoxContainer.new()
	settings.add_theme_constant_override("separation", 14)
	card.add_child(settings)
	settings.add_child(_label("Set up a local match", 22, TEXT))
	setup_count = _spin_row(settings, "Players", 2, 8, 2)
	setup_rolls = _spin_row(settings, "Market rolls per player", 1, 50, 5)
	setup_windows = _spin_row(settings, "Trading windows", 1, 50, 8)
	setup_count.value_changed.connect(_refresh_name_fields)
	page.add_child(_label("PLAYER NAMES", 12, MUTED))
	name_fields.clear()
	names_box = VBoxContainer.new()
	names_box.add_theme_constant_override("separation", 8)
	page.add_child(names_box)
	_refresh_name_fields(2)
	setup_notice = _label(notice, 13, RED)
	page.add_child(setup_notice)
	page.add_child(_spacer(12))
	var start_button := _button("START MATCH", GREEN)
	start_button.pressed.connect(_start_match)
	page.add_child(start_button)
	if FileAccess.file_exists(SAVE_PATH):
		var resume_button := _button("RESUME SAVED MATCH", PANEL_HI)
		resume_button.pressed.connect(_load_match)
		page.add_child(resume_button)
	page.add_child(_label("Pass and play on one screen · prices move in fixed cents", 12, MUTED))


func _refresh_name_fields(_value: float) -> void:
	var previous: Array[String] = []
	for field in name_fields:
		previous.append(field.text)
	for child in names_box.get_children():
		child.queue_free()
	name_fields.clear()
	var count: int = int(setup_count.value)
	for index in range(count):
		var row := HBoxContainer.new()
		row.add_child(_label("PLAYER %d" % (index + 1), 12, MUTED))
		var field := LineEdit.new()
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.placeholder_text = "Name %d" % (index + 1)
		field.text = previous[index] if index < previous.size() else "Player %d" % (index + 1)
		row.add_child(field)
		names_box.add_child(row)
		name_fields.append(field)


func _start_match() -> void:
	var names: Array[String] = []
	for field in name_fields:
		names.append(field.text.strip_edges())
	game = MatchStateType.new()
	var result: Dictionary = game.start(names, int(setup_rolls.value), int(setup_windows.value))
	if not bool(result.get("ok", false)):
		notice = str(result.get("message", "Could not start the match."))
		setup_notice.text = notice
		return
	notice = "The opening trading window is ready."
	_build_game()


func _build_game() -> void:
	if handoff_pending:
		_build_handoff()
		return
	_clear()
	var page := _page()
	var header := HFlowContainer.new()
	page.add_child(header)
	header.add_child(_brand_mark(44))
	var title := _label("BLACK MONDAY", 27, TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var phase_text := _label("", 14, GOLD)
	phase_text.name = "PhaseText"
	header.add_child(phase_text)
	var save_button := _button("SAVE", PANEL_HI)
	save_button.pressed.connect(_save_match)
	header.add_child(save_button)
	var load_button := _button("LOAD", PANEL_HI)
	load_button.disabled = not FileAccess.file_exists(SAVE_PATH)
	load_button.pressed.connect(_load_match)
	header.add_child(load_button)
	var help_button := _button("RULES", PANEL_HI)
	help_button.pressed.connect(func(): rules_dialog.popup_centered())
	header.add_child(help_button)
	var menu_button := _button("MENU", PANEL_HI)
	menu_button.pressed.connect(_build_setup)
	header.add_child(menu_button)

	var narrow_layout: bool = _should_stack_layout()
	narrow_layout_active = narrow_layout
	var columns: BoxContainer
	if narrow_layout:
		columns = VBoxContainer.new()
	else:
		columns = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 16)
	page.add_child(columns)
	var market_panel := _panel(columns)
	market_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	market_panel.size_flags_stretch_ratio = 1.55
	var market_content := VBoxContainer.new()
	market_content.add_theme_constant_override("separation", 8)
	market_panel.add_child(market_content)
	market_content.add_child(_label("MARKET BOARD", 12, MUTED))
	for asset in MarketRules.ASSETS:
		var asset_button := _button("", PANEL_HI)
		asset_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		asset_button.pressed.connect(_select_asset.bind(asset))
		asset_button.name = "Asset_" + asset
		market_content.add_child(asset_button)

	var action_panel := _panel(columns)
	action_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var action_content := VBoxContainer.new()
	action_content.add_theme_constant_override("separation", 12)
	action_panel.add_child(action_content)
	action_content.add_child(_label("CURRENT TURN", 12, MUTED))
	var turn_text := _label("", 23, TEXT)
	turn_text.name = "TurnText"
	action_content.add_child(turn_text)
	var cash_text := _label("", 16, GREEN)
	cash_text.name = "CashText"
	action_content.add_child(cash_text)
	var selected_text := _label("", 14, GOLD)
	selected_text.name = "SelectedText"
	action_content.add_child(selected_text)
	var quantity_row := HBoxContainer.new()
	quantity_row.add_child(_label("Shares", 13, MUTED))
	var quantity := SpinBox.new()
	quantity.name = "Quantity"
	quantity.min_value = 1
	quantity.max_value = 999999
	quantity.value = trade_quantity
	quantity.value_changed.connect(func(value: float): trade_quantity = int(value))
	quantity_row.add_child(quantity)
	action_content.add_child(quantity_row)
	var trade_buttons := HBoxContainer.new()
	var buy_button := _button("BUY", GREEN)
	buy_button.name = "BuyButton"
	buy_button.pressed.connect(_buy_selected)
	trade_buttons.add_child(buy_button)
	var sell_button := _button("SELL", RED)
	sell_button.name = "SellButton"
	sell_button.pressed.connect(_sell_selected)
	trade_buttons.add_child(sell_button)
	action_content.add_child(trade_buttons)
	var end_turn := _button("END TRADE TURN", GOLD)
	end_turn.name = "EndTurnButton"
	end_turn.pressed.connect(_finish_trade_turn)
	action_content.add_child(end_turn)
	var roll_button := _button("ROLL MARKET EVENT", GREEN)
	roll_button.name = "RollButton"
	roll_button.pressed.connect(_roll_market)
	action_content.add_child(roll_button)
	var message := _label("", 13, TEXT)
	message.name = "NoticeText"
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	action_content.add_child(message)
	var standings_title := _label("PLAYER STANDINGS", 12, MUTED)
	action_content.add_child(standings_title)
	var standings := _label("", 14, TEXT)
	standings.name = "StandingsText"
	action_content.add_child(standings)

	var history_panel := _panel(page)
	history_panel.custom_minimum_size.y = 320 if narrow_layout else 174
	var history_content := VBoxContainer.new()
	history_content.add_theme_constant_override("separation", 4)
	history_panel.add_child(history_content)
	history_content.add_child(_label("PRICE HISTORY · EACH ASSET SCALED TO ITS OWN RANGE", 11, MUTED))
	var history_body: BoxContainer
	if narrow_layout:
		history_body = VBoxContainer.new()
	else:
		history_body = HBoxContainer.new()
	history_body.add_theme_constant_override("separation", 12)
	history_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_content.add_child(history_body)
	market_chart = MarketChartType.new()
	market_chart.name = "MarketChart"
	market_chart.custom_minimum_size.y = 140
	market_chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	market_chart.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_body.add_child(market_chart)
	var event_log_column := VBoxContainer.new()
	if not narrow_layout:
		event_log_column.custom_minimum_size.x = 260
	event_log_column.custom_minimum_size.y = 116 if narrow_layout else 0
	event_log_column.add_theme_constant_override("separation", 4)
	history_body.add_child(event_log_column)
	event_log_column.add_child(_label("RECENT EVENTS", 10, MUTED))
	var history_text := RichTextLabel.new()
	history_text.name = "HistoryText"
	history_text.bbcode_enabled = false
	history_text.scroll_following = true
	history_text.fit_content = false
	history_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_text.add_theme_font_size_override("normal_font_size", 11)
	event_log_column.add_child(history_text)
	_update_game_view()


func _build_handoff() -> void:
	_clear()
	var page := _page()
	var title := _label("PASS THE MARKET", 32, GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)
	page.add_child(_spacer(42))
	var next_player: String = str(game.players[game.active_player]["name"])
	var prompt := _label("Pass the device to %s" % next_player, 24, TEXT)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(prompt)
	var detail := _label("Press ready when %s is at the screen." % next_player, 14, MUTED)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(detail)
	page.add_child(_spacer(32))
	var ready_button := _button("READY TO TRADE", GREEN)
	ready_button.pressed.connect(func():
		handoff_pending = false
		_build_game()
	)
	page.add_child(ready_button)
	var help_button := _button("RULES", PANEL_HI)
	help_button.pressed.connect(func(): rules_dialog.popup_centered())
	page.add_child(help_button)


func _update_game_view() -> void:
	if game == null:
		return
	var phase_text := _find_named("PhaseText")
	var turn_text := _find_named("TurnText")
	var cash_text := _find_named("CashText")
	var selected_text := _find_named("SelectedText")
	var buy_button := _find_named("BuyButton") as Button
	var sell_button := _find_named("SellButton") as Button
	var end_turn := _find_named("EndTurnButton") as Button
	var roll_button := _find_named("RollButton") as Button
	var message := _find_named("NoticeText")
	var standings_text := _find_named("StandingsText")
	var history_text := _find_named("HistoryText") as RichTextLabel
	if phase_text == null:
		return
	var in_trade: bool = game.phase == "trading"
	var in_market: bool = game.phase == "market"
	if in_trade:
		phase_text.text = "TRADING WINDOW %d / %d" % [game.trade_windows_completed + 1, game.trade_windows_total]
		turn_text.text = "%s's turn" % game.players[game.active_player]["name"]
		cash_text.text = "Cash: %s" % _money(int(game.players[game.active_player]["cash_cents"]))
	else:
		phase_text.text = "MARKET EVENT %d / %d" % [game.market_rolls_completed + 1, game.market_rolls_total] if in_market else "MATCH COMPLETE"
		turn_text.text = "%s rolls" % game.players[game.active_player]["name"] if in_market else "Final standings"
		cash_text.text = ""
	selected_text.text = "%s  ·  price %s  ·  owned %d" % [selected_asset,
		_money(int(game.prices[selected_asset])), int(game.players[game.active_player]["shares"].get(selected_asset, 0))]
	for asset in MarketRules.ASSETS:
		var asset_button := _find_named("Asset_" + asset) as Button
		var price: int = int(game.prices[asset])
		var held: int = int(game.players[game.active_player]["shares"].get(asset, 0))
		var selection_marker: String = "▶ " if asset == selected_asset else "  "
		asset_button.text = "%s%s   %s   ·   %d shares" % [selection_marker, asset, _money(price), held]
		asset_button.modulate = GOLD if asset == selected_asset else TEXT
		asset_button.tooltip_text = "Select %s; current price %s" % [asset, _money(price)]
	buy_button.visible = in_trade
	sell_button.visible = in_trade
	end_turn.visible = in_trade
	roll_button.visible = in_market
	message.text = notice
	if game.phase == "complete":
		message.text = "All market events are complete. Final net worth is shown below."
	var standings_lines: PackedStringArray = []
	for place in range(game.standings().size()):
		var entry: Dictionary = game.standings()[place]
		standings_lines.append("%d. %s   %s" % [place + 1, entry["name"], _money(int(entry["net_worth_cents"]))])
	standings_text.text = "\n".join(standings_lines)
	market_chart.set_event_history(game.event_history)
	var history_lines: PackedStringArray = []
	var first_visible_event: int = maxi(0, game.event_history.size() - 8)
	for index in range(game.event_history.size() - 1, first_visible_event - 1, -1):
		history_lines.append(str(game.event_history[index]["message"]))
	history_text.text = "\n".join(history_lines)


func _select_asset(asset: String) -> void:
	selected_asset = asset
	_update_game_view()


func _buy_selected() -> void:
	var result: Dictionary = game.buy(game.active_player, selected_asset, trade_quantity)
	notice = "Bought %d %s share(s)." % [trade_quantity, selected_asset] if result.get("ok", false) else str(result.get("message", "Purchase failed."))
	_update_game_view()


func _sell_selected() -> void:
	var result: Dictionary = game.sell(game.active_player, selected_asset, trade_quantity)
	notice = "Sold %d %s share(s)." % [trade_quantity, selected_asset] if result.get("ok", false) else str(result.get("message", "Sale failed."))
	_update_game_view()


func _finish_trade_turn() -> void:
	var previous_player: int = game.active_player
	var result: Dictionary = game.finish_trade_turn()
	notice = str(result.get("message", ""))
	if game.phase == "trading" and game.active_player != previous_player:
		handoff_pending = true
	_build_game()


func _roll_market() -> void:
	var result: Dictionary = game.roll_market_event()
	notice = str(result.get("message", "Market event failed."))
	if game.phase == "trading":
		handoff_pending = true
	_build_game()


func _save_match() -> void:
	if game == null:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		notice = "Could not write save file (error %d)." % FileAccess.get_open_error()
		_update_game_view()
		return
	file.store_string(JSON.stringify(game.to_save_data(), "\t"))
	file.flush()
	file.close()
	notice = "Match saved."
	_build_game()


func _load_match() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		_show_load_error("No saved match was found.")
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		_show_load_error("Could not read save file (error %d)." % FileAccess.get_open_error())
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		_show_load_error("The save file is unreadable.")
		return
	var restored: MatchState = MatchStateType.new()
	var result: Dictionary = restored.restore_save_data(parsed)
	if not bool(result.get("ok", false)):
		_show_load_error(str(result.get("message", "The save file is invalid.")))
		return
	game = restored
	handoff_pending = game.phase == "trading"
	notice = "Match resumed."
	_build_game()


func _show_load_error(message: String) -> void:
	notice = message
	if game == null:
		_build_setup()
		setup_notice.text = notice
	else:
		_update_game_view()


func _find_named(target_name: String) -> Node:
	return find_child(target_name, true, false)


func _should_stack_layout() -> bool:
	return get_window().size.x < 1000


func _on_window_size_changed() -> void:
	if game == null or handoff_pending:
		return
	var should_stack: bool = _should_stack_layout()
	if should_stack != narrow_layout_active:
		_build_game()


func _page() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "PageScroll"
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 26)
	scroll.add_child(margin)
	var root := VBoxContainer.new()
	root.name = "Page"
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 12)
	margin.add_child(root)
	return root


func _card(parent: Control) -> PanelContainer:
	var panel := _panel(parent)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return panel


func _panel(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(PANEL, 12))
	parent.add_child(panel)
	return panel


func _spin_row(parent: Control, caption: String, minimum: int, maximum: int, initial: int) -> SpinBox:
	var row := HBoxContainer.new()
	var label := _label(caption, 14, TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	var spin := SpinBox.new()
	spin.min_value = minimum
	spin.max_value = maximum
	spin.value = initial
	spin.custom_minimum_size.x = 120
	row.add_child(spin)
	parent.add_child(row)
	return spin


func _button(caption: String, color: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_color_override("font_hover_color", TEXT)
	button.add_theme_stylebox_override("normal", _style(PANEL_HI, 8))
	button.add_theme_stylebox_override("hover", _style(color.darkened(0.35), 8))
	button.add_theme_stylebox_override("pressed", _style(color.darkened(0.5), 8))
	return button


func _brand_mark(mark_size: float) -> TextureRect:
	var mark := TextureRect.new()
	mark.texture = load("res://assets/brand/ticker_mark.svg")
	mark.custom_minimum_size = Vector2(mark_size, mark_size)
	mark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mark.tooltip_text = "Black Monday market mark"
	return mark


func _label(caption: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	return spacer


func _money(cents: int) -> String:
	return "$%d.%02d" % [int(cents / 100.0), abs(cents) % 100]


func _clear() -> void:
	for child in get_children():
		if child == rules_dialog:
			continue
		remove_child(child)
		child.queue_free()
