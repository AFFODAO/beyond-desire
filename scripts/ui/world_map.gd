extends Control
class_name CityWorldMap

const MAP_PLACES := [
	{"name":"Casa", "full":"Casa do protagonista", "at":Vector2(86, 116)},
	{"name":"Café", "full":"Café da Esquina", "at":Vector2(201, 116)},
	{"name":"Lojas", "full":"Lojas", "at":Vector2(366, 116)},
	{"name":"Praça", "full":"Praça da Cidade", "at":Vector2(300, 74)},
	{"name":"Parque", "full":"Parque", "at":Vector2(465, 111)},
	{"name":"Praia", "full":"Praia", "at":Vector2(561, 158)},
	{"name":"Residencial", "full":"Distrito residencial", "at":Vector2(82, 251)},
	{"name":"Restaurante", "full":"Restaurante", "at":Vector2(200, 251)},
	{"name":"Entretenimento", "full":"Distrito de entretenimento", "at":Vector2(366, 251)},
	{"name":"Casas das heroínas", "full":"Casas das heroínas", "at":Vector2(493, 251)},
	{"name":"Rua principal", "full":"Rua principal", "at":Vector2(255, 195)},
	{"name":"Comercial", "full":"Distrito comercial", "at":Vector2(378, 137)}
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	queue_redraw()

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(0.035, 0.055, 0.075, 0.88))
	draw_rect(Rect2(28, 22, 584, 316), Color("273744"))
	draw_rect(Rect2(32, 26, 576, 308), Color("e1d4b4"))
	draw_rect(Rect2(38, 32, 564, 296), Color("8aa875"))
	# City roads and walkways form a connected, readable miniature layout.
	draw_rect(Rect2(50, 155, 510, 42), Color("58636a"))
	draw_rect(Rect2(292, 48, 42, 260), Color("58636a"))
	draw_rect(Rect2(50, 144, 510, 11), Color("cabe9a"))
	draw_rect(Rect2(50, 197, 510, 11), Color("cabe9a"))
	draw_rect(Rect2(280, 48, 12, 260), Color("cabe9a"))
	draw_rect(Rect2(334, 48, 12, 260), Color("cabe9a"))
	# Park canopy, plaza paving, beach sand and animated water.
	draw_rect(Rect2(422, 84, 128, 57), Color("5d9158"))
	draw_rect(Rect2(429, 91, 114, 43), Color("75a866"))
	draw_rect(Rect2(273, 47, 80, 76), Color("d4c59e"))
	draw_rect(Rect2(548, 144, 22, 64), Color("ddca90"))
	draw_rect(Rect2(570, 144, 30, 64), Color("4389a0"))
	for y in range(151, 205, 12): draw_rect(Rect2(575 + (y % 3) * 4, y, 12, 2), Color("9bd0c5"))
	var font := get_theme_default_font()
	draw_string(font, Vector2(48, 48), "BEYOND DESIRE  /  MAPA DA CIDADE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("253540"))
	draw_string(font, Vector2(48, 322), "M / Esc: fechar     □ conhecido     ▫ ainda não visitado", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("34434a"))
	for place in MAP_PLACES:
		var position: Vector2 = place.at
		var is_known := GameManager.discovered.has(place.full)
		var marker_color := Color("e8d28b") if is_known else Color("68766c")
		draw_rect(Rect2(position - Vector2(5, 5), Vector2(10, 10)), Color("303b3f"))
		draw_rect(Rect2(position - Vector2(3, 3), Vector2(6, 6)), marker_color)
		var label_color := Color("253540") if is_known else Color("5a625c")
		draw_string(font, position + Vector2(8, 4), place.name, HORIZONTAL_ALIGNMENT_LEFT, 100, 9, label_color)
