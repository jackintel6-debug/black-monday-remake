extends Control

const MatchStateType = preload("res://scripts/match_state.gd")
const MarketChartType = preload("res://scripts/market_chart.gd")
const SAVE_PATH: String = "user://black_monday_save.json"
const SETTINGS_PATH: String = "user://black_monday_settings.cfg"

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
var trade_quantity_player: int = -1
var notice: String = ""
var rules_dialog: AcceptDialog
var handoff_pending: bool = false
var market_chart: MarketChart
var narrow_layout_active: bool = false
var large_text_enabled: bool = false
var reduce_motion_enabled: bool = false
var roll_animation_active: bool = false
var roll_player_name: String = ""
var sound_enabled: bool = true
var sound_volume: float = 0.5
var sfx_player: AudioStreamPlayer
var roll_sfx_player: AudioStreamPlayer
var audio_dialog: AcceptDialog
var audio_enabled_check: CheckButton
var volume_slider: HSlider
var volume_value_label: Label
var preview_sfx_buttons: Array[Button] = []


func _ready() -> void:
	get_window().size_changed.connect(_on_window_size_changed)
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		large_text_enabled = bool(settings.get_value("accessibility", "large_text", false))
		reduce_motion_enabled = bool(settings.get_value("accessibility", "reduce_motion", false))
		sound_enabled = bool(settings.get_value("audio", "enabled", true))
		sound_volume = float(settings.get_value("audio", "volume", 0.5))
	rules_dialog = AcceptDialog.new()
	rules_dialog.title = "HOW TO PLAY"
	rules_dialog.dialog_text = "THE AIM\nFinish with the highest net worth: your cash plus the value of your shares.\n\nTRADE\nPlayers take turns buying or selling whole shares at the prices shown. Select a\ncategory, set the share amount, then choose BUY or SELL. Pass the screen when\nprompted. Trading ends when every player has taken a turn.\n\nWATCH THE MARKET\nAfter each trading window, every player takes the configured number of market\nrolls. A roll chooses a category, a move of 5, 10, 15, 20, or 25 cents, and Up,\nDown, or Dividend. Up and Down change the price by that many cents per share.\nA Dividend pays that many cents for each share held if the category is priced\nat $1.00 or more.\n\nSPLITS AND CRASHES\nWhen an Up or Down move reaches $2.00, shares in that category double and its\nprice resets to $1.00. When a Down move takes the price to $0.00 or less, those\nshares are lost and the price resets to $1.00. The final market batch happens\nafter the last trading window; then the game ranks players by net worth."
	rules_dialog.min_size = Vector2i(560, 390)
	add_child(rules_dialog)
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SfxPlayer"
	add_child(sfx_player)
	roll_sfx_player = AudioStreamPlayer.new()
	roll_sfx_player.name = "RollSfxPlayer"
	add_child(roll_sfx_player)
	_build_audio_dialog()
	_build_setup()


func _build_setup() -> void:
	game = null
	handoff_pending = false
	notice = ""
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
	var accessibility_row := HBoxContainer.new()
	accessibility_row.alignment = BoxContainer.ALIGNMENT_END
	accessibility_row.add_theme_constant_override("separation", 8)
	page.add_child(accessibility_row)
	var text_size_button := _button(_text_size_caption(), PANEL_HI)
	text_size_button.pressed.connect(_toggle_large_text)
	accessibility_row.add_child(text_size_button)
	var motion_button := _button(_motion_caption(), PANEL_HI)
	motion_button.pressed.connect(_toggle_reduce_motion)
	accessibility_row.add_child(motion_button)
	var sound_button := _button(_sound_caption(), PANEL_HI)
	sound_button.name = "SoundToggle"
	sound_button.pressed.connect(_toggle_sound)
	accessibility_row.add_child(sound_button)
	var audio_settings_button := _button("AUDIO", PANEL_HI)
	audio_settings_button.pressed.connect(_open_audio_dialog)
	accessibility_row.add_child(audio_settings_button)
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
	var how_to_play_button := _button("HOW TO PLAY", PANEL_HI)
	how_to_play_button.pressed.connect(func(): rules_dialog.popup_centered())
	page.add_child(how_to_play_button)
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
		field.add_theme_font_size_override("font_size", roundi(16.0 * _text_scale()))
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
	if game != null and game.phase == "trading":
		if trade_quantity_player != game.active_player:
			trade_quantity = 1
			trade_quantity_player = game.active_player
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
	var text_size_button := _button(_text_size_caption(), PANEL_HI)
	text_size_button.pressed.connect(_toggle_large_text)
	header.add_child(text_size_button)
	var motion_button := _button(_motion_caption(), PANEL_HI)
	motion_button.pressed.connect(_toggle_reduce_motion)
	header.add_child(motion_button)
	var sound_button := _button(_sound_caption(), PANEL_HI)
	sound_button.name = "SoundToggle"
	sound_button.pressed.connect(_toggle_sound)
	header.add_child(sound_button)
	var audio_settings_button := _button("AUDIO", PANEL_HI)
	audio_settings_button.pressed.connect(_open_audio_dialog)
	header.add_child(audio_settings_button)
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
		var asset_row := HBoxContainer.new()
		asset_row.name = "AssetRow_" + asset
		asset_row.add_theme_constant_override("separation", 8)
		market_content.add_child(asset_row)
		var asset_button := _button("", PANEL_HI)
		asset_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		asset_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		asset_button.pressed.connect(_select_asset.bind(asset))
		asset_button.name = "Asset_" + asset
		asset_row.add_child(asset_button)
		var movement_label := _label("", 16, TEXT)
		movement_label.name = "Movement_" + asset
		movement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		movement_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		asset_row.add_child(movement_label)

	var action_panel := _panel(columns)
	action_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var action_content := VBoxContainer.new()
	action_content.add_theme_constant_override("separation", 12)
	action_panel.add_child(action_content)
	action_content.add_child(_label("CURRENT TURN", 12, MUTED))
	var turn_text := _label("", 23, TEXT)
	turn_text.name = "TurnText"
	action_content.add_child(turn_text)
	var roll_title := _label("MARKET ROLL", 11, MUTED)
	roll_title.name = "RollTitle"
	action_content.add_child(roll_title)
	var reel_row := HBoxContainer.new()
	reel_row.name = "RollReels"
	reel_row.add_theme_constant_override("separation", 8)
	action_content.add_child(reel_row)
	var reel_specs: Array[Dictionary] = [
		{"name": "ReelCategory", "caption": "CATEGORY", "value": "—", "color": Color("50c9b0"), "width_ratio": 1.6},
		{"name": "ReelAmount", "caption": "CENTS", "value": "—", "color": Color("f2bd55"), "width_ratio": 1.0},
		{"name": "ReelAction", "caption": "ACTION", "value": "—", "color": Color("c38be8"), "width_ratio": 1.35}
	]
	for spec in reel_specs:
		var reel := _panel(reel_row)
		reel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reel.size_flags_stretch_ratio = float(spec["width_ratio"])
		var reel_content := VBoxContainer.new()
		reel_content.add_theme_constant_override("separation", 3)
		reel.add_child(reel_content)
		var caption := _label(str(spec["caption"]), 10, MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reel_content.add_child(caption)
		var value := _label(str(spec["value"]), 15, spec["color"])
		value.name = str(spec["name"])
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		reel_content.add_child(value)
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
	market_chart.set_text_scale(_text_scale())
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
	var event_heading := HBoxContainer.new()
	event_heading.add_theme_constant_override("separation", 8)
	event_log_column.add_child(event_heading)
	var recent_title := _label("RECENT EVENTS", 10, MUTED)
	recent_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	event_heading.add_child(recent_title)
	var full_history_button := _button("FULL HISTORY", PANEL_HI)
	full_history_button.name = "FullHistoryButton"
	full_history_button.custom_minimum_size.y = roundi(30.0 * _text_scale())
	full_history_button.add_theme_font_size_override("font_size", roundi(11.0 * _text_scale()))
	full_history_button.disabled = game.event_history.is_empty()
	full_history_button.pressed.connect(_open_full_history)
	event_heading.add_child(full_history_button)
	var history_text := RichTextLabel.new()
	history_text.name = "HistoryText"
	history_text.bbcode_enabled = false
	history_text.scroll_following = false
	history_text.scroll_active = false
	history_text.fit_content = true
	history_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_text.add_theme_font_size_override("normal_font_size", roundi(11.0 * _text_scale()))
	event_log_column.add_child(history_text)
	var history_window := Window.new()
	history_window.name = "FullHistoryWindow"
	history_window.title = "BLACK MONDAY · FULL ROLL HISTORY"
	history_window.size = Vector2i(680, 520)
	history_window.min_size = Vector2i(440, 320)
	history_window.close_requested.connect(func(): history_window.hide())
	history_window.hide()
	add_child(history_window)
	var history_margin := MarginContainer.new()
	history_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for margin_name in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		history_margin.add_theme_constant_override(margin_name, 20)
	history_window.add_child(history_margin)
	var history_window_content := VBoxContainer.new()
	history_window_content.add_theme_constant_override("separation", 10)
	history_margin.add_child(history_window_content)
	history_window_content.add_child(_label("ROLLS · NEWEST FIRST", 13, MUTED))
	var full_history_text := RichTextLabel.new()
	full_history_text.name = "FullHistoryText"
	full_history_text.bbcode_enabled = false
	full_history_text.fit_content = false
	full_history_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	full_history_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	full_history_text.add_theme_font_size_override("normal_font_size", roundi(15.0 * _text_scale()))
	history_window_content.add_child(full_history_text)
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
	var show_roll_display: bool = in_market or roll_animation_active or not game.event_history.is_empty()
	(_find_named("RollTitle") as Label).visible = show_roll_display
	(_find_named("RollReels") as HBoxContainer).visible = show_roll_display
	if roll_animation_active:
		phase_text.text = "MARKET ROLL"
		turn_text.text = "%s's roll" % roll_player_name
		cash_text.text = ""
	elif in_trade:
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
		var movement_label := _find_named("Movement_" + asset) as Label
		var price: int = int(game.prices[asset])
		var held: int = int(game.players[game.active_player]["shares"].get(asset, 0))
		var selection_marker: String = "▶ " if asset == selected_asset else "  "
		var movement_text: String = ""
		var movement_color: Color = TEXT
		if not roll_animation_active and not game.event_history.is_empty():
			var latest_event: Dictionary = game.event_history.back()
			if str(latest_event.get("asset", "")) == asset:
				var direction: String = str(latest_event.get("direction", ""))
				var amount: int = int(latest_event.get("amount_cents", 0))
				if direction == MarketRules.DIRECTION_UP:
					movement_text = "UP +%d¢" % amount
					movement_color = GREEN
				elif direction == MarketRules.DIRECTION_DOWN:
					movement_text = "DOWN −%d¢" % amount
					movement_color = RED
				elif direction == MarketRules.DIRECTION_DIVIDEND:
					movement_text = "DIVIDEND %d¢" % amount
					movement_color = GOLD
		asset_button.text = "%s%s   %s   ·   %d shares" % [selection_marker, asset, _money(price), held]
		asset_button.modulate = _asset_color(asset) if asset == selected_asset else TEXT
		asset_button.tooltip_text = "Select %s; current price %s" % [asset, _money(price)]
		movement_label.text = movement_text
		movement_label.add_theme_color_override("font_color", movement_color)
	buy_button.visible = in_trade
	sell_button.visible = in_trade
	end_turn.visible = in_trade
	roll_button.visible = in_market
	roll_button.disabled = roll_animation_active
	message.text = "" if roll_animation_active else notice
	if game.phase == "complete":
		message.text = "All market events are complete. Final net worth is shown below."
	var standings_lines: PackedStringArray = []
	for place in range(game.standings().size()):
		var entry: Dictionary = game.standings()[place]
		standings_lines.append("%d. %s   %s" % [place + 1, entry["name"], _money(int(entry["net_worth_cents"]))])
	standings_text.text = "\n".join(standings_lines)
	market_chart.set_event_history(game.event_history)
	var history_lines: PackedStringArray = []
	var visible_event_count: int = game.event_history.size() - (1 if roll_animation_active else 0)
	var first_visible_event: int = maxi(0, visible_event_count - 4)
	for index in range(visible_event_count - 1, first_visible_event - 1, -1):
		history_lines.append(str(game.event_history[index]["message"]))
	history_text.text = "\n".join(history_lines)
	var full_history_text := _find_named("FullHistoryText") as RichTextLabel
	if full_history_text != null:
		full_history_text.text = _full_history_text()
	var full_history_button := _find_named("FullHistoryButton") as Button
	if full_history_button != null:
		full_history_button.disabled = game.event_history.size() <= (1 if roll_animation_active else 0)


func _open_full_history() -> void:
	var history_window := _find_named("FullHistoryWindow") as Window
	var full_history_text := _find_named("FullHistoryText") as RichTextLabel
	if history_window == null or full_history_text == null:
		return
	full_history_text.text = _full_history_text()
	history_window.popup_centered()


func _full_history_text() -> String:
	var lines: PackedStringArray = []
	var visible_event_count: int = game.event_history.size() - (1 if roll_animation_active else 0)
	for index in range(visible_event_count - 1, -1, -1):
		lines.append("%d. %s" % [index + 1, str(game.event_history[index]["message"])])
	return "\n".join(lines)


func _select_asset(asset: String) -> void:
	selected_asset = asset
	_update_game_view()


func _asset_color(asset: String) -> Color:
	match asset:
		"Gold":
			return Color("f2bd55")
		"Commodities":
			return Color("50c9b0")
		"Industry":
			return Color("69a9ed")
		"Real Estate":
			return Color("c38be8")
		"Transportation":
			return Color("ed8f55")
		"Petroleum":
			return Color("84c66b")
	return TEXT


func _buy_selected() -> void:
	var result: Dictionary = game.buy(game.active_player, selected_asset, trade_quantity)
	notice = "Bought %d %s share(s)." % [trade_quantity, selected_asset] if result.get("ok", false) else str(result.get("message", "Purchase failed."))
	if bool(result.get("ok", false)):
		_play_sfx("buy")
	_update_game_view()


func _sell_selected() -> void:
	var result: Dictionary = game.sell(game.active_player, selected_asset, trade_quantity)
	notice = "Sold %d %s share(s)." % [trade_quantity, selected_asset] if result.get("ok", false) else str(result.get("message", "Sale failed."))
	if bool(result.get("ok", false)):
		_play_sfx("sell")
	_update_game_view()


func _finish_trade_turn() -> void:
	var previous_player: int = game.active_player
	var result: Dictionary = game.finish_trade_turn()
	notice = str(result.get("message", ""))
	if game.phase == "trading" and game.active_player != previous_player:
		handoff_pending = true
	_build_game()


func _roll_market() -> void:
	if roll_animation_active:
		return
	roll_player_name = str(game.players[game.active_player]["name"])
	var result: Dictionary = game.roll_market_event()
	notice = str(result.get("message", "Market event failed."))
	if not bool(result.get("ok", false)):
		_build_game()
		return
	roll_animation_active = true
	_build_game()
	var handoff_after_roll: bool = game.phase == "trading"
	if not reduce_motion_enabled:
		_start_roll_sfx()
	await _animate_roll_reels(result)
	if not reduce_motion_enabled:
		_stop_roll_sfx()
	_play_sfx("market")
	roll_animation_active = false
	if handoff_after_roll:
		handoff_pending = true
		_build_handoff()
		return
	if not reduce_motion_enabled:
		_animate_market_asset(str(result.get("asset", "")))
	_update_game_view()


func _animate_roll_reels(result: Dictionary) -> void:
	var category_label := _find_named("ReelCategory") as Label
	var amount_label := _find_named("ReelAmount") as Label
	var action_label := _find_named("ReelAction") as Label
	if category_label == null or amount_label == null or action_label == null:
		return
	var amount_options: Array[String] = []
	for amount in MarketRules.PRICE_STEPS_CENTS:
		amount_options.append("%d¢" % int(amount))
	var action_options: Array[String] = ["UP", "DOWN", "DIVIDEND"]
	var final_category: String = str(result["asset"])
	var final_amount: String = "%d¢" % int(result["amount_cents"])
	var final_action: String = str(result["direction"]).to_upper()
	var outcome_color: Color = _market_action_color(final_action)
	amount_label.add_theme_color_override("font_color", outcome_color)
	if reduce_motion_enabled:
		category_label.text = final_category
		amount_label.text = final_amount
		action_label.text = final_action
		_set_reel_value_color(category_label, final_category, "category")
		_set_reel_value_color(action_label, final_action, "action")
		selected_asset = final_category
		_update_game_view()
		return
	await _spin_roll_reel(category_label, MarketRules.ASSETS, final_category, "category")
	selected_asset = final_category
	_update_game_view()
	await _spin_roll_reel(amount_label, amount_options, final_amount)
	await _spin_roll_reel(action_label, action_options, final_action, "action")


func _spin_roll_reel(reel: Label, options: Array, final_value: String, color_mode: String = "") -> void:
	var delays: Array[float] = [0.035, 0.04, 0.045, 0.055, 0.07, 0.09, 0.12, 0.16, 0.21]
	for delay in delays:
		reel.text = str(options[randi_range(0, options.size() - 1)])
		_set_reel_value_color(reel, reel.text, color_mode)
		await get_tree().create_timer(delay).timeout
	reel.text = final_value
	_set_reel_value_color(reel, final_value, color_mode)
	var tween := create_tween()
	tween.tween_property(reel, "scale", Vector2(1.12, 1.12), 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(reel, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_reel_value_color(reel: Label, value: String, color_mode: String) -> void:
	if color_mode == "category":
		reel.add_theme_color_override("font_color", _asset_color(value))
	elif color_mode == "action":
		reel.add_theme_color_override("font_color", _market_action_color(value))


func _market_action_color(action: String) -> Color:
	match action:
		"UP":
			return GREEN
		"DOWN":
			return RED
		"DIVIDEND":
			return GOLD
	return TEXT


func _animate_market_asset(asset: String) -> void:
	var asset_button := _find_named("Asset_" + asset) as Button
	if asset_button == null:
		return
	var animated_row: Control = asset_button.get_parent() as Control
	animated_row.pivot_offset = animated_row.size * 0.5
	var tween := create_tween()
	tween.tween_property(animated_row, "scale", Vector2(1.045, 1.045), 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(animated_row, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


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
	if game == null:
		_build_setup()
		notice = message
		setup_notice.text = notice
	else:
		notice = message
		_update_game_view()


func _find_named(target_name: String) -> Node:
	return find_child(target_name, true, false)


func _should_stack_layout() -> bool:
	return get_window().size.x < 1000


func _text_scale() -> float:
	return 1.2 if large_text_enabled else 1.0


func _text_size_caption() -> String:
	return "TEXT: LARGE" if large_text_enabled else "TEXT: NORMAL"


func _motion_caption() -> String:
	return "MOTION: REDUCED" if reduce_motion_enabled else "MOTION: NORMAL"


func _toggle_large_text() -> void:
	large_text_enabled = not large_text_enabled
	_save_audio_settings()
	if game == null:
		_build_setup()
	else:
		_build_game()


func _toggle_reduce_motion() -> void:
	reduce_motion_enabled = not reduce_motion_enabled
	_save_audio_settings()
	if game == null:
		_build_setup()
	else:
		_build_game()


func _build_audio_dialog() -> void:
	audio_dialog = AcceptDialog.new()
	audio_dialog.title = "SOUND SETTINGS"
	audio_dialog.dialog_text = ""
	audio_dialog.min_size = Vector2i(460, 260)
	add_child(audio_dialog)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	audio_dialog.add_child(content)
	audio_enabled_check = CheckButton.new()
	audio_enabled_check.text = "Sound effects"
	audio_enabled_check.button_pressed = sound_enabled
	audio_enabled_check.toggled.connect(_on_audio_enabled_toggled)
	content.add_child(audio_enabled_check)
	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 10)
	content.add_child(volume_row)
	volume_row.add_child(_label("Volume", 14, TEXT))
	volume_slider = HSlider.new()
	volume_slider.min_value = 0.0
	volume_slider.max_value = 1.0
	volume_slider.step = 0.05
	volume_slider.value = sound_volume
	volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume_slider.editable = sound_enabled
	volume_slider.value_changed.connect(_on_audio_volume_changed)
	volume_row.add_child(volume_slider)
	volume_value_label = _label("%d%%" % roundi(sound_volume * 100.0), 13, MUTED)
	volume_value_label.custom_minimum_size.x = 42
	volume_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume_row.add_child(volume_value_label)
	var preview_row := HBoxContainer.new()
	preview_row.add_theme_constant_override("separation", 8)
	content.add_child(preview_row)
	var preview_label := _label("Preview", 14, TEXT)
	preview_label.custom_minimum_size.x = 62
	preview_row.add_child(preview_label)
	preview_sfx_buttons.clear()
	for cue in ["buy", "sell", "market", "roll"]:
		var preview_button := _button(str(cue).to_upper(), PANEL_HI)
		preview_button.disabled = not sound_enabled
		preview_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if cue == "roll":
			preview_button.pressed.connect(_preview_roll_sfx)
		else:
			preview_button.pressed.connect(_play_sfx.bind(str(cue)))
		preview_row.add_child(preview_button)
		preview_sfx_buttons.append(preview_button)


func _open_audio_dialog() -> void:
	audio_enabled_check.button_pressed = sound_enabled
	volume_slider.value = sound_volume
	volume_slider.editable = sound_enabled
	volume_value_label.text = "%d%%" % roundi(sound_volume * 100.0)
	audio_dialog.popup_centered()


func _on_audio_enabled_toggled(enabled: bool) -> void:
	sound_enabled = enabled
	_sync_roll_sfx()
	volume_slider.editable = sound_enabled
	for preview_button in preview_sfx_buttons:
		preview_button.disabled = not sound_enabled
	_save_audio_settings()
	_refresh_sound_toggle()


func _on_audio_volume_changed(value: float) -> void:
	sound_volume = value
	volume_value_label.text = "%d%%" % roundi(sound_volume * 100.0)
	_save_audio_settings()


func _save_audio_settings() -> void:
	var settings := ConfigFile.new()
	settings.set_value("accessibility", "large_text", large_text_enabled)
	settings.set_value("accessibility", "reduce_motion", reduce_motion_enabled)
	settings.set_value("audio", "enabled", sound_enabled)
	settings.set_value("audio", "volume", sound_volume)
	settings.save(SETTINGS_PATH)


func _toggle_sound() -> void:
	sound_enabled = not sound_enabled
	_sync_roll_sfx()
	_save_audio_settings()
	_refresh_sound_toggle()
	for preview_button in preview_sfx_buttons:
		preview_button.disabled = not sound_enabled
	if audio_enabled_check != null:
		audio_enabled_check.button_pressed = sound_enabled
	if volume_slider != null:
		volume_slider.editable = sound_enabled


func _refresh_sound_toggle() -> void:
	var sound_button := _find_named("SoundToggle") as Button
	if sound_button != null:
		sound_button.text = _sound_caption()


func _sync_roll_sfx() -> void:
	if sound_enabled and roll_animation_active and not reduce_motion_enabled:
		_start_roll_sfx()
	else:
		_stop_roll_sfx()


func _sound_caption() -> String:
	return "SOUND: ON" if sound_enabled else "SOUND: OFF"


func _play_sfx(cue: String) -> void:
	if not sound_enabled:
		return
	var start_frequency: float = 660.0
	var end_frequency: float = 720.0
	var duration: float = 0.085
	match cue:
		"buy":
			start_frequency = 740.0
			end_frequency = 880.0
		"sell":
			start_frequency = 440.0
			end_frequency = 330.0
		"market":
			start_frequency = 520.0
			end_frequency = 920.0
			duration = 0.13
	sfx_player.stop()
	sfx_player.volume_db = linear_to_db(maxf(sound_volume, 0.001))
	sfx_player.stream = _make_tone(start_frequency, end_frequency, duration)
	sfx_player.play()


func _preview_roll_sfx() -> void:
	_start_roll_sfx()
	await get_tree().create_timer(1.2).timeout
	_stop_roll_sfx()


func _start_roll_sfx() -> void:
	if not sound_enabled or roll_sfx_player.playing:
		return
	roll_sfx_player.volume_db = linear_to_db(maxf(sound_volume, 0.001))
	roll_sfx_player.stream = _make_roll_loop()
	roll_sfx_player.play()


func _stop_roll_sfx() -> void:
	if roll_sfx_player != null:
		roll_sfx_player.stop()


func _make_roll_loop() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var frame_count: int = 9261
	var pcm := PackedByteArray()
	pcm.resize(frame_count * 2)
	var click_frames: Array[int] = [440, 2315, 4740, 6720, 8260]
	var click_pitches: Array[float] = [760.0, 920.0, 680.0, 850.0, 720.0]
	var click_levels: Array[float] = [0.72, 0.48, 0.62, 0.42, 0.3]
	for frame in range(frame_count):
		var sample_value: float = 0.0
		for click_index in range(click_frames.size()):
			var age: int = frame - click_frames[click_index]
			if age < 0:
				continue
			var click_time: float = float(age) / float(sample_rate)
			if click_time > 0.045:
				continue
			var decay: float = exp(-click_time * 92.0)
			var pitch: float = click_pitches[click_index]
			var body: float = sin(TAU * pitch * click_time) * decay
			var wooden_tone: float = sin(TAU * pitch * 1.83 * click_time) * decay * 0.28
			sample_value += (body + wooden_tone) * click_levels[click_index]
		var bed_envelope: float = sin(PI * float(frame) / float(frame_count))
		var soft_rumble: float = sin(TAU * 115.0 * float(frame) / float(sample_rate)) * bed_envelope * 0.025
		var sample: int = roundi((sample_value * 0.24 + soft_rumble) * 32767.0)
		pcm.encode_s16(frame * 2, clampi(sample, -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frame_count
	return stream


func _make_tone(start_frequency: float, end_frequency: float, duration: float) -> AudioStreamWAV:
	var sample_rate: int = 22050
	var frame_count: int = roundi(float(sample_rate) * duration)
	var pcm := PackedByteArray()
	pcm.resize(frame_count * 2)
	var phase: float = 0.0
	for frame in range(frame_count):
		var progress: float = float(frame) / float(frame_count)
		var frequency: float = lerpf(start_frequency, end_frequency, progress)
		phase += TAU * frequency / float(sample_rate)
		var attack: float = minf(1.0, float(frame) / 260.0)
		var release: float = minf(1.0, float(frame_count - frame) / 900.0)
		var sample: int = roundi(sin(phase) * attack * release * 6500.0)
		pcm.encode_s16(frame * 2, clampi(sample, -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = pcm
	return stream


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
	spin.add_theme_font_size_override("font_size", roundi(16.0 * _text_scale()))
	row.add_child(spin)
	parent.add_child(row)
	return spin


func _button(caption: String, color: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = roundi(42.0 * _text_scale())
	button.add_theme_font_size_override("font_size", roundi(16.0 * _text_scale()))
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
	label.add_theme_font_size_override("font_size", roundi(float(font_size) * _text_scale()))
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
		if child == rules_dialog or child == audio_dialog or child == sfx_player or child == roll_sfx_player:
			continue
		remove_child(child)
		child.queue_free()
