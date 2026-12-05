class_name CardView
extends Control
## Kartın görünümü. Sahne dosyası gerektirmez, arayüzünü koddan kurar.
## Kullanım:
##   var kart := CardView.new()
##   kart.setup(load("res://kartlar/veriler/kalkan_duvari.tres"))
##   add_child(kart)

signal card_clicked(card: CardView)

const CARD_SIZE := Vector2(200, 300)
const HOVER_SCALE := 1.08

## Her sınıfın çerçeve rengi
const SINIF_RENKLERI := {
	CardData.Sinif.TANK: Color("#4a7bd1"),
	CardData.Sinif.DESTEK: Color("#3fae6a"),
	CardData.Sinif.HASARCI: Color("#d1494a"),
	CardData.Sinif.KONTROLCU: Color("#9a5bd1"),
}

var data: CardData
var secili := false

## Elde yerleşim için: hover'da kart bu değerlere göre büyür/kalkar
var temel_olcek := 1.0
var temel_konum := Vector2.ZERO
var temel_rotasyon := 0.0
var temel_z := 0
## 0'dan büyükse hover'da kart bu kadar piksel yukarı kalkar ve tam boyuta gelir
var yukselme := 0.0

var _frame_style: StyleBoxFlat
var _susleme: NinePatchRect
var _art_zemin: StyleBoxFlat
var _art: TextureRect
var _art_golge: TextureRect
var _isima: TextureRect
var _govde: TextureRect
var _isim_stili: StyleBoxFlat
var _tip_stili: StyleBoxFlat
var _name_label: Label
var _type_label: Label
var _desc_label: RichTextLabel
var _mana_label: Label
var _tween: Tween


func _init() -> void:
	custom_minimum_size = CARD_SIZE
	size = CARD_SIZE
	pivot_offset = CARD_SIZE / 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	Ipucu.baglan(self, func(): return Ipucu.kart_metni(data) if data else "")
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	resized.connect(func(): pivot_offset = size / 2.0)


func setup(card_data: CardData) -> void:
	data = card_data
	_refresh()


## Kartın görsel ortası `merkez` noktasına gelecek şekilde yerleştirir.
func yerlestir(merkez: Vector2, olcek: float, rotasyon: float = 0.0, p_yukselme: float = 0.0) -> void:
	temel_olcek = olcek
	temel_rotasyon = rotasyon
	yukselme = p_yukselme
	temel_konum = merkez - size / 2.0
	position = temel_konum
	scale = Vector2.ONE * olcek
	rotation = rotasyon


func set_secili(deger: bool) -> void:
	secili = deger
	_frame_style.border_color = Color.GOLD if secili else _sinif_rengi().darkened(0.45)
	_frame_style.set_border_width_all(5 if secili else 2)
	if _susleme:
		_susleme.self_modulate = Color.GOLD if secili else _sinif_rengi().lightened(0.15)


# --- Arayüz kurulumu ---------------------------------------------------------

func _build() -> void:
	# Çerçeve (sınıf renginde koyu zemin)
	var frame := Panel.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_style = StyleBoxFlat.new()
	_frame_style.bg_color = Color("#1e1b2e")
	_frame_style.set_corner_radius_all(12)
	_frame_style.set_border_width_all(3)
	_frame_style.shadow_color = Color(0, 0, 0, 0.45)
	_frame_style.shadow_size = 6
	_frame_style.shadow_offset = Vector2(0, 3)
	frame.add_theme_stylebox_override("panel", _frame_style)
	add_child(frame)

	# Üstten aşağı koyulaşan renk geçişi
	_govde = TextureRect.new()
	_govde.position = Vector2(6, 6)
	_govde.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_govde.size = CARD_SIZE - Vector2(12, 12)
	_govde.stretch_mode = TextureRect.STRETCH_SCALE
	_govde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_govde.texture = _gecis_dokusu(Color.BLACK, Color.BLACK, false)
	add_child(_govde)

	# Kenney süslü çerçevesi (sınıf rengine boyanır)
	_susleme = NinePatchRect.new()
	if ResourceLoader.exists(Arayuz.KART_CERCEVESI):
		_susleme.texture = load(Arayuz.KART_CERCEVESI)
	_susleme.patch_margin_left = 18
	_susleme.patch_margin_right = 18
	_susleme.patch_margin_top = 18
	_susleme.patch_margin_bottom = 18
	_susleme.position = Vector2(4, 4)
	_susleme.size = CARD_SIZE - Vector2(8, 8)
	_susleme.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_susleme)

	# İsim şeridi
	var isim_seridi := Panel.new()
	isim_seridi.position = Vector2(14, 9)
	isim_seridi.size = Vector2(172, 27)
	isim_seridi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_isim_stili = StyleBoxFlat.new()
	_isim_stili.set_corner_radius_all(8)
	_isim_stili.set_border_width_all(1)
	isim_seridi.add_theme_stylebox_override("panel", _isim_stili)
	add_child(isim_seridi)
	_name_label = _make_label(Vector2(16, 9), Vector2(168, 27), 16)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_name_label.add_theme_constant_override("outline_size", 4)

	# Görsel alanı: koyu zemin + ortada kartın renginde ışıma
	var zemin := Panel.new()
	zemin.position = Vector2(12, 40)
	zemin.size = Vector2(176, 130)
	zemin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_zemin = StyleBoxFlat.new()
	_art_zemin.set_corner_radius_all(8)
	_art_zemin.bg_color = Color("#2a2540")
	zemin.add_theme_stylebox_override("panel", _art_zemin)
	add_child(zemin)

	_isima = TextureRect.new()
	_isima.position = Vector2(14, 42)
	_isima.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_isima.size = Vector2(172, 126)
	_isima.stretch_mode = TextureRect.STRETCH_SCALE
	_isima.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_isima)

	# İkonun gölgesi
	_art_golge = TextureRect.new()
	_art_golge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art_golge.position = Vector2(46, 53)
	_art_golge.size = Vector2(116, 114)
	_art_golge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art_golge.self_modulate = Color(0, 0, 0, 0.55)
	_art_golge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art_golge)

	_art = TextureRect.new()
	_art.position = Vector2(12, 40)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.size = Vector2(176, 130)
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_art)

	# Tip şeridi (Koruma / Kontrol / Saldırı / İyileştirme renginde)
	var tip_seridi := Panel.new()
	tip_seridi.position = Vector2(30, 173)
	tip_seridi.size = Vector2(140, 20)
	tip_seridi.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_stili = StyleBoxFlat.new()
	_tip_stili.set_corner_radius_all(10)
	_tip_stili.set_border_width_all(1)
	tip_seridi.add_theme_stylebox_override("panel", _tip_stili)
	add_child(tip_seridi)
	_type_label = _make_label(Vector2(30, 173), Vector2(140, 20), 12)
	_type_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_type_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_type_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_type_label.add_theme_constant_override("outline_size", 3)

	# Açıklama: sayılar ve anahtar kelimeler renkli
	_desc_label = RichTextLabel.new()
	_desc_label.bbcode_enabled = true
	_desc_label.scroll_active = false
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_label.position = Vector2(14, 197)
	_desc_label.size = Vector2(172, 94)
	_desc_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_desc_label.add_theme_font_size_override("normal_font_size", 13)
	_desc_label.add_theme_font_size_override("bold_font_size", 14)
	_desc_label.add_theme_color_override("default_color", Color("#ece6f6"))
	_desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_desc_label)

	# Mana taşı (sol üst köşe)
	var mana_gem := Panel.new()
	mana_gem.position = Vector2(-10, -10)
	mana_gem.size = Vector2(40, 40)
	mana_gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gem_style := StyleBoxFlat.new()
	gem_style.bg_color = Color("#2a6fd6")
	gem_style.set_corner_radius_all(20)
	gem_style.set_border_width_all(3)
	gem_style.border_color = Color("#d8ecff")
	gem_style.shadow_color = Color(0.2, 0.5, 1.0, 0.6)
	gem_style.shadow_size = 5
	mana_gem.add_theme_stylebox_override("panel", gem_style)
	add_child(mana_gem)
	# Taşın üstündeki parlama
	var parilti := Panel.new()
	parilti.position = Vector2(9, 6)
	parilti.size = Vector2(14, 8)
	parilti.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var parilti_stili := StyleBoxFlat.new()
	parilti_stili.bg_color = Color(1, 1, 1, 0.35)
	parilti_stili.set_corner_radius_all(5)
	parilti.add_theme_stylebox_override("panel", parilti_stili)
	mana_gem.add_child(parilti)

	_mana_label = Label.new()
	_mana_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mana_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mana_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mana_label.add_theme_font_size_override("font_size", 20)
	_mana_label.add_theme_color_override("font_outline_color", Color("#0a2a66"))
	_mana_label.add_theme_constant_override("outline_size", 5)
	_mana_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mana_gem.add_child(_mana_label)


func _make_label(pos: Vector2, label_size: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.clip_text = true
	label.size = label_size
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


## Doğrusal (dikey) ya da merkezden dışa (radyal) renk geçişi dokusu
static func _gecis_dokusu(ic: Color, dis: Color, radyal: bool) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, ic)
	g.set_color(1, dis)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 64
	t.height = 64
	if radyal:
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
	else:
		t.fill_from = Vector2(0.5, 0.0)
		t.fill_to = Vector2(0.5, 1.0)
	return t


const TIP_RENKLERI := {
	CardData.Tip.KORUMA: Color("#3f7fd8"),
	CardData.Tip.KONTROL: Color("#8a54d6"),
	CardData.Tip.SALDIRI: Color("#d8453a"),
	CardData.Tip.IYILESTIRME: Color("#3eb46a"),
}


## Kartın "elementi": ikon ve ışıma rengi kartın ne yaptığına göre seçilir
func _element_rengi() -> Color:
	var ad := data.kart_adi.to_lower()
	match data.etki:
		CardData.Etki.ZEHIR, CardData.Etki.ZEHIR_PATLAT:
			return Color("#7bea4a")
		CardData.Etki.IYILESTIRME, CardData.Etki.DIRILT:
			return Color("#ffe07a")
		CardData.Etki.ZIRH, CardData.Etki.AGGRO, CardData.Etki.DIKEN, CardData.Etki.ZIRH_HASARI, CardData.Etki.KALKAN_KIR:
			return Color("#8cc4ff")
		CardData.Etki.ISARET, CardData.Etki.ZAYIFLAT, CardData.Etki.SERSEMLET, CardData.Etki.GUC_KIR:
			return Color("#d197ff")
		CardData.Etki.KART_CEK, CardData.Etki.GUC:
			return Color("#5ee6ff")
		CardData.Etki.KAN:
			return Color("#ff4d6a")
	if data.ek_etki == CardData.EkEtki.ZEHIR:
		return Color("#9be05a")
	if "buz" in ad:
		return Color("#9ae8ff")
	if "şimşek" in ad or "yıldırım" in ad:
		return Color("#fff27a")
	if "ışık" in ad or "kutsal" in ad or "arındırıcı" in ad:
		return Color("#ffe48a")
	match data.sinif:
		CardData.Sinif.HASARCI: return Color("#ff8a3a")
		CardData.Sinif.KONTROLCU: return Color("#ffcf6a")
		CardData.Sinif.TANK: return Color("#ff7a5a")
	return Color("#ffd27a")


## Açıklamadaki sayıları ve anahtar kelimeleri renklendirir
const ANAHTAR_RENKLER := {
	"zehir": "#8bea5a", "zehri": "#8bea5a", "zehrin": "#8bea5a",
	"zırh": "#8cc4ff", "zırhı": "#8cc4ff", "kalkanını": "#8cc4ff",
	"hasar": "#ff8a6a", "hasarı": "#ff8a6a", "hasarını": "#ff8a6a",
	"can": "#7deb8f", "canla": "#7deb8f",
	"mana": "#6fc0ff", "kart": "#5ee6ff",
	"işaretler": "#d197ff", "işaretler,": "#d197ff",
	"güç": "#ffb347", "gücünü": "#ffb347",
}


static func renkli_aciklama(metin: String) -> String:
	var cikti: PackedStringArray = []
	for kelime in metin.split(" "):
		var cekirdek := kelime.rstrip(".,;:!").to_lower()
		var son := kelime.substr(kelime.rstrip(".,;:!").length())
		var govde := kelime.substr(0, kelime.length() - son.length())
		var sayi := govde.lstrip("+-%").is_valid_int() or (govde.ends_with("'nin") or govde.ends_with("'un")) and govde.split("'")[0].lstrip("%").is_valid_int()
		if sayi:
			cikti.append("[color=#ffd86a][b]%s[/b][/color]%s" % [govde, son])
		elif ANAHTAR_RENKLER.has(cekirdek):
			cikti.append("[color=%s]%s[/color]%s" % [ANAHTAR_RENKLER[cekirdek], govde, son])
		else:
			cikti.append(kelime)
	return "[center]" + " ".join(cikti) + "[/center]"


func _refresh() -> void:
	if data == null:
		return
	_name_label.text = data.kart_adi
	_mana_label.text = str(data.mana)
	_type_label.text = "%s · %s" % [CardData.sinif_adi(data.sinif), CardData.tip_adi(data.tip)]
	_desc_label.text = renkli_aciklama(data.aciklama_metni())
	var renk := _sinif_rengi()
	var element := _element_rengi()
	var tip_renk: Color = TIP_RENKLERI.get(data.tip, Color.GRAY)

	_frame_style.bg_color = renk.darkened(0.72)
	_govde.texture = _gecis_dokusu(renk.darkened(0.42), renk.darkened(0.82), false)
	_isim_stili.bg_color = renk.darkened(0.15)
	_isim_stili.border_color = renk.lightened(0.35)
	_tip_stili.bg_color = tip_renk.darkened(0.2)
	_tip_stili.border_color = tip_renk.lightened(0.35)
	_type_label.modulate = Color.WHITE

	_art_zemin.bg_color = renk.darkened(0.78)
	_art_zemin.border_color = element.darkened(0.25)
	_art_zemin.set_border_width_all(2)
	var isik := element
	isik.a = 0.75
	var sonuk := element.darkened(0.6)
	sonuk.a = 0.0
	_isima.texture = _gecis_dokusu(isik, sonuk, true)

	_art.texture = data.resim()
	_art_golge.texture = null
	if data.gorsel:
		# Gerçek çizim: alanı doldur, renklendirme yok
		_art.position = Vector2(12, 40)
		_art.size = Vector2(176, 130)
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_art.self_modulate = Color.WHITE
		_isima.visible = false
	else:
		# İkon: ortada, elementin renginde, gölgeli
		_isima.visible = true
		_art.position = Vector2(42, 48)
		_art.size = Vector2(116, 114)
		_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_art.self_modulate = element.lightened(0.15)
		_art_golge.texture = _art.texture
	set_secili(secili)


func _sinif_rengi() -> Color:
	if data == null:
		return Color.GRAY
	return SINIF_RENKLERI.get(data.sinif, Color.GRAY)


# --- Etkileşim --------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		card_clicked.emit(self)


func _on_hover(ustunde: bool) -> void:
	if _tween:
		_tween.kill()
	z_index = 50 if ustunde else temel_z
	# Godot tıklamayı ağaçtaki sıraya göre dağıtır: üstüne gelinen kartı en öne al ki
	# yanındaki (özellikle seçilip yukarı kalkmış) kart tıklamayı çalmasın.
	if ustunde and get_parent() != null:
		move_to_front()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if yukselme > 0.0:
		var olcek := 1.0 if ustunde else temel_olcek
		var konum := temel_konum - Vector2(0, yukselme) if ustunde else temel_konum
		_tween.tween_property(self, "scale", Vector2.ONE * olcek, 0.12)
		_tween.tween_property(self, "position", konum, 0.12)
		_tween.tween_property(self, "rotation", 0.0 if ustunde else temel_rotasyon, 0.12)
	else:
		var hedef := Vector2.ONE * temel_olcek * (HOVER_SCALE if ustunde else 1.0)
		_tween.tween_property(self, "scale", hedef, 0.12)
