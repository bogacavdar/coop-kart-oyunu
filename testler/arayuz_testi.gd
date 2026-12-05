extends SceneTree
## Arayüz testi: oyunu açar ve bütün akışı (harita, savaş, ödül, dinlenme, gizem,
## deste seçici) senin yerine adım adım oynar. Ekran kodundaki hataları yakalar.

var oyun: Node
var sure := 0.0
var bekleme := 0.0
var adim := 0
## Aynı yazı için tekrar tekrar hata basmamak için
var _bildirilen := {}


func _initialize() -> void:
	Engine.time_scale = 6.0
	oyun = load("res://oyun.tscn").instantiate()
	root.add_child(oyun)


var _gizem_turu := 0
var _gizem: Control


## Gizem ekranını farklı olaylarla açıp taşan yazı arar (normal akış oraya uğramayabilir)
func _gizem_kontrolu() -> bool:
	if _gizem and is_instance_valid(_gizem):
		_tasan_yazilari_bul(_gizem)
		_gizem.queue_free()
		_gizem = null
		_gizem_turu += 1
		return _gizem_turu < 12
	var kosu := Kosu.new(oyun.havuz, CardData.Sinif.HASARCI, 0, [])
	_gizem = GizemEkrani.new(kosu)
	root.add_child(_gizem)
	return true


func _process(delta: float) -> bool:
	if _gizem_turu < 12 and oyun.havuz:
		if _gizem_kontrolu():
			return false
		print("TEST: gizem ekranı 12 kez açıldı, taşma kontrolü yapıldı")
	sure += delta / Engine.time_scale
	bekleme -= delta
	if oyun.sonuc_ekraninda or sure > 100.0:
		print("ARAYUZ TESTI TAMAM: %d adım, kazanılan savaş %d, koşu %s" % [
			adim, oyun.kosu.kazanilan_savas if oyun.kosu else 0,
			"bitti" if oyun.sonuc_ekraninda else "zaman doldu"])
		return true
	if bekleme <= 0.0:
		bekleme = 0.6
		adim += 1
		_tasan_yazilari_bul(oyun)
		oyun.otomatik_adim()
	return false


## Ekranın dışına taşan ya da kutusunun dev boyuta büyüdüğü yazıları yakalar
## (genişlik, satır kaydırma ayarından önce verilirse Godot kutuyu metin boyuna büyütür)
func _tasan_yazilari_bul(dugum: Node) -> void:
	for c in dugum.get_children():
		_tasan_yazilari_bul(c)
	if not (dugum is Label or dugum is Button):
		return
	var k := dugum as Control
	if not k.is_visible_in_tree() or k.get_global_rect().size.x <= 0:
		return
	var r := k.get_global_rect()
	var metin: String = k.text
	if metin.strip_edges().is_empty():
		return
	# Yazının gerçekten çizildiği yatay alan (kutu değil)
	var yazi_tipi := k.get_theme_font("font")
	var punto := k.get_theme_font_size("font_size")
	var en := 0.0
	for satir in metin.split("\n"):
		en = maxf(en, yazi_tipi.get_string_size(satir, HORIZONTAL_ALIGNMENT_LEFT, -1, punto).x)
	var kaydirmali: bool = dugum is Label and (dugum as Label).autowrap_mode != TextServer.AUTOWRAP_OFF
	if kaydirmali:
		en = minf(en, r.size.x)
	var hiza := HORIZONTAL_ALIGNMENT_CENTER
	if dugum is Label:
		hiza = (dugum as Label).horizontal_alignment
	var bas := r.position.x + (r.size.x - en) / 2.0
	if hiza == HORIZONTAL_ALIGNMENT_LEFT:
		bas = r.position.x
	elif hiza == HORIZONTAL_ALIGNMENT_RIGHT:
		bas = r.end.x - en
	# Satır kaydırmalı bir yazının kutusu ekrandan genişse ayar sırası yanlıştır
	var sisik := kaydirmali and r.size.x > 1300.0
	if sisik or bas < -2.0 or bas + en > 1282.0:
		var anahtar := "%s|%s" % [k.get_path(), metin.left(30)]
		if not _bildirilen.has(anahtar):
			_bildirilen[anahtar] = true
			push_error("TEST HATASI: yazı ekrandan taşıyor (x %d..%d, kutu %d..%d): %s" % [bas, bas + en, r.position.x, r.end.x, metin.left(60)])
