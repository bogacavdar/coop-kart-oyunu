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


func _process(delta: float) -> bool:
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
	if r.position.x < -2.0 or r.end.x > 1282.0:
		var anahtar := "%s|%s" % [k.get_path(), metin.left(30)]
		if not _bildirilen.has(anahtar):
			_bildirilen[anahtar] = true
			push_error("TEST HATASI: yazı ekrandan taşıyor (x %d..%d): %s" % [r.position.x, r.end.x, metin.left(60)])
