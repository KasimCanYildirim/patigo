extends Node2D

const KUTUCUK_SAHNE = preload("res://Sahneler/Kutucuk.tscn")
const TOPLAM_KUTU = 46
const KUTU_BOYUTU = 28.0
const HARITA_YOLU = "res://Assets/pixel_harita.webp"
const FONT_YOLU = "res://Assets/oyun_fontu.ttf"
const MERKEZ_KONUM = Vector2(640, 360)

const KARAKTERLER = [
	{"ad": "Şövalye", "renk": Color("#3b82f6"), "yol": "res://Assets/piyon_1.webp", "ozel": "Zırh (İlk hasarı bloklar)"},
	{"ad": "Büyücü",  "renk": Color("#ef4444"), "yol": "res://Assets/piyon_2.webp", "ozel": "Rün Ustalığı (Güçlü kıvılcım)"},
	{"ad": "Okçu",    "renk": Color("#22c55e"), "yol": "res://Assets/piyon_3.webp", "ozel": "Keskin Adım (+1 Zar)"},
	{"ad": "Haydut",  "renk": Color("#eab308"), "yol": "res://Assets/piyon_4.webp", "ozel": "Çeviklik (Rakip taşta %50 kaçış)"}
]

@onready var arka_plan: TextureRect = $TextureRect
@onready var patika: Path2D = $Patika
@onready var kutucuklar_kapsayici: Node2D = $Kutucuklar
@onready var piyonlar_kapsayici: Node2D = $Piyonlar
@onready var durum_yazisi: Label = $"Arayüz/DurumYazısı"
@onready var zar_butonu: Button = $"Arayüz/ZarButonu"
@onready var arayuz_kapsayici: CanvasLayer = $"Arayüz"

var oyuncu_sayisi: int = 2
var secilen_karakter_indexleri: Array = [0, 1, 2, 3]

var kutular: Array = []
var oyuncular: Array = []
var piyon_gorselleri: Array = []
var piyon_icerikleri: Array = []
var oyuncu_kartlari: Array = []
var oyuncu_kalp_kutulari: Array = []

var siradaki_oyuncu: int = 0
var tur_sayisi: int = 1
var yon: int = 1
var ek_zar_bonusu: int = 0
var islem_suruyor: bool = false
var oyun_bitti: bool = false
var oyun_aktif: bool = false
var duraklatildi: bool = false
var ses_acik: bool = true

var kamera: Camera2D
var lobi_karartma: ColorRect
var lobi_paneli: PanelContainer
var duraklat_paneli: PanelContainer
var rehber_paneli: PanelContainer
var zafer_paneli: PanelContainer
var zafer_metni: Label
var zar_gorseli: PanelContainer
var zar_etiketi: Label
var hud_kapsayici: VBoxContainer
var alt_bilgi_etiketi: Label
var riskli_zar_butonu: Button
var esya_kullan_butonu: Button
var yeniden_oyna_butonu: Button
var duraklat_butonu: Button
var rehber_butonu: Button
var ses_butonu: Button
var parcacik_efekti: CPUParticles2D
var ses_oynatici: AudioStreamPlayer
var sfx_oynatici: AudioStreamPlayer

var esya_isimleri = [
	"Halat", "Meşale", "Su Matarası", "Panzehir", "Çadır",
	"Balta", "Eski Anahtar", "Kürek", "Et", "Şans Nalı"
]

var tehlike_isimleri = [
	"Kırık Köprü (Halat lazım!)",
	"Karanlık Mağara (Meşale lazım!)",
	"Orman Yangını (Su Matarası lazım!)",
	"Zehirli Sarmaşık (Panzehir lazım!)",
	"Şiddetli Fırtına (Çadır lazım!)",
	"Devrilmiş Ağaç (Balta lazım!)",
	"Kilitli Geçit (Eski Anahtar lazım!)",
	"Çamur Bataklığı (Kürek lazım!)",
	"Vahşi Ayı (Et lazım!)",
	"Uğursuz Tuzak (Şans Nalı lazım!)"
]

func _ready() -> void:
	randomize()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_tree().root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND

	if ResourceLoader.exists(FONT_YOLU):
		var tema = Theme.new()
		tema.default_font = load(FONT_YOLU)
		get_tree().root.theme = tema

	if arka_plan and ResourceLoader.exists(HARITA_YOLU):
		arka_plan.texture = load(HARITA_YOLU)

	kamera_kur()
	parcacik_sistemi_kur()
	ortam_sesi_baslat()
	ust_butonlari_kur()
	durum_yazisi_duzenle()
	alt_bilgi_kur()
	zar_butonu_duzenle()
	riskli_zar_butonu_kur()
	esya_butonu_kur()
	yeniden_oyna_butonu_kur()
	duraklat_paneli_kur()
	rehber_paneli_kur()
	zafer_paneli_kur()

	zar_butonu.pressed.connect(func(): _zar_at_islemi(false))
	zar_animasyon_paneli_kur()
	lobi_ekrani_kur()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if rehber_paneli.visible:
				rehber_paneli.visible = false
			elif oyun_aktif and not oyun_bitti:
				duraklat_degistir()
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			if oyun_aktif and not duraklatildi and zar_butonu.visible and not zar_butonu.disabled and not islem_suruyor and not oyun_bitti and not rehber_paneli.visible:
				_zar_at_islemi(false)

func duraklat_degistir() -> void:
	if not oyun_aktif or oyun_bitti: return
	duraklatildi = not duraklatildi
	duraklat_paneli.visible = duraklatildi
	efekt_sesi_cal(460.0 if duraklatildi else 620.0, 1100)
	buton_durumlarini_guncelle()

func ana_menuye_don() -> void:
	efekt_sesi_cal(420.0, 1500)
	duraklatildi = false
	oyun_aktif = false
	oyun_bitti = false
	islem_suruyor = false
	ek_zar_bonusu = 0
	yon = 1
	siradaki_oyuncu = 0
	tur_sayisi = 1

	kamera_sifirla(0.15)
	duraklat_paneli.visible = false
	rehber_paneli.visible = false
	zafer_paneli.visible = false
	zar_gorseli.visible = false

	for c in kutucuklar_kapsayici.get_children():
		c.queue_free()
	kutular.clear()

	for c in piyonlar_kapsayici.get_children():
		c.queue_free()
	oyuncular.clear()
	piyon_gorselleri.clear()
	piyon_icerikleri.clear()

	if hud_kapsayici:
		hud_kapsayici.queue_free()
		hud_kapsayici = null
	oyuncu_kartlari.clear()
	oyuncu_kalp_kutulari.clear()

	durum_yazisi.visible = false
	alt_bilgi_etiketi.visible = false
	zar_butonu.visible = false
	riskli_zar_butonu.visible = false
	esya_kullan_butonu.visible = false
	yeniden_oyna_butonu.visible = false
	duraklat_butonu.visible = false

	lobi_karartma.visible = true
	lobi_paneli.visible = true

func kamera_kur() -> void:
	kamera = Camera2D.new()
	kamera.position = MERKEZ_KONUM
	kamera.zoom = Vector2.ONE
	add_child(kamera)
	kamera.make_current()

func kamera_odakla(hedef_konum: Vector2, yakinlasma: float = 1.08, sure: float = 0.25) -> void:
	if not kamera: return
	var odak = MERKEZ_KONUM.lerp(hedef_konum, 0.35)
	var t = create_tween()
	t.set_parallel(true)
	t.tween_property(kamera, "position", odak, sure).set_trans(Tween.TRANS_SINE)
	t.tween_property(kamera, "zoom", Vector2(yakinlasma, yakinlasma), sure).set_trans(Tween.TRANS_SINE)

func kamera_sifirla(sure: float = 0.3) -> void:
	if not kamera: return
	var t = create_tween()
	t.set_parallel(true)
	t.tween_property(kamera, "position", MERKEZ_KONUM, sure).set_trans(Tween.TRANS_SINE)
	t.tween_property(kamera, "zoom", Vector2.ONE, sure).set_trans(Tween.TRANS_SINE)

func kayan_bildirim(konum: Vector2, metin: String, renk: Color) -> void:
	var etiket = Label.new()
	etiket.text = metin
	etiket.position = konum + Vector2(-60, -38)
	etiket.size = Vector2(120, 24)
	etiket.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	etiket.z_index = 50
	etiket.add_theme_font_size_override("font_size", 13)
	etiket.add_theme_color_override("font_color", renk)
	etiket.add_theme_color_override("font_outline_color", Color("#090d16"))
	etiket.add_theme_constant_override("outline_size", 4)
	add_child(etiket)

	var t = create_tween()
	t.set_parallel(true)
	t.tween_property(etiket, "position:y", etiket.position.y - 26.0, 0.85).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(etiket, "modulate:a", 0.0, 0.85).set_delay(0.15)
	t.chain().tween_callback(etiket.queue_free)

func parcacik_sistemi_kur() -> void:
	parcacik_efekti = CPUParticles2D.new()
	parcacik_efekti.emitting = false
	parcacik_efekti.one_shot = true
	parcacik_efekti.amount = 18
	parcacik_efekti.lifetime = 0.45
	parcacik_efekti.explosiveness = 0.85
	parcacik_efekti.spread = 180.0
	parcacik_efekti.initial_velocity_min = 35.0
	parcacik_efekti.initial_velocity_max = 95.0
	parcacik_efekti.gravity = Vector2(0, 140)
	parcacik_efekti.scale_amount_min = 3.0
	parcacik_efekti.scale_amount_max = 6.0
	add_child(parcacik_efekti)

func parcacik_patlat(konum: Vector2, renk: Color, adet: int = 16) -> void:
	if not parcacik_efekti: return
	parcacik_efekti.position = konum
	parcacik_efekti.color = renk
	parcacik_efekti.amount = adet
	parcacik_efekti.restart()
	parcacik_efekti.emitting = true

func ortam_sesi_baslat() -> void:
	ses_oynatici = AudioStreamPlayer.new()
	var gen = AudioStreamGenerator.new()
	gen.mix_rate = 22050
	gen.buffer_length = 0.2
	ses_oynatici.stream = gen
	ses_oynatici.volume_db = -18.0
	add_child(ses_oynatici)
	ses_oynatici.play()

	sfx_oynatici = AudioStreamPlayer.new()
	var sfx_gen = AudioStreamGenerator.new()
	sfx_gen.mix_rate = 22050
	sfx_gen.buffer_length = 0.15
	sfx_oynatici.stream = sfx_gen
	sfx_oynatici.volume_db = -10.0
	add_child(sfx_oynatici)

func ust_butonlari_kur() -> void:
	duraklat_butonu = Button.new()
	duraklat_butonu.position = Vector2(1102, 16)
	duraklat_butonu.size = Vector2(48, 42)
	duraklat_butonu.text = "||"
	duraklat_butonu.visible = false
	duraklat_butonu.add_theme_font_size_override("font_size", 17)
	rpg_buton_stili(duraklat_butonu, Color("#1c1917"), Color("#f59e0b"))
	duraklat_butonu.pressed.connect(duraklat_degistir)
	arayuz_kapsayici.add_child(duraklat_butonu)

	rehber_butonu = Button.new()
	rehber_butonu.position = Vector2(1158, 16)
	rehber_butonu.size = Vector2(48, 42)
	rehber_butonu.text = "?"
	rehber_butonu.add_theme_font_size_override("font_size", 18)
	rpg_buton_stili(rehber_butonu, Color("#1c1917"), Color("#fbbf24"))
	rehber_butonu.pressed.connect(func():
		efekt_sesi_cal(640.0, 1100)
		rehber_paneli.visible = not rehber_paneli.visible
	)
	arayuz_kapsayici.add_child(rehber_butonu)

	ses_butonu = Button.new()
	ses_butonu.position = Vector2(1214, 16)
	ses_butonu.size = Vector2(48, 42)
	ses_butonu.text = "SES"
	ses_butonu.add_theme_font_size_override("font_size", 13)
	rpg_buton_stili(ses_butonu, Color("#1c1917"), Color("#b45309"))
	ses_butonu.pressed.connect(func():
		ses_acik = not ses_acik
		ses_butonu.text = "SES" if ses_acik else "YOK"
		if ses_oynatici:
			ses_oynatici.volume_db = -18.0 if ses_acik else -80.0
		if sfx_oynatici:
			sfx_oynatici.volume_db = -10.0 if ses_acik else -80.0
	)
	arayuz_kapsayici.add_child(ses_butonu)

func duraklat_paneli_kur() -> void:
	duraklat_paneli = PanelContainer.new()
	duraklat_paneli.position = Vector2(410, 195)
	duraklat_paneli.size = Vector2(460, 310)
	duraklat_paneli.visible = false
	duraklat_paneli.z_index = 65

	var stil = StyleBoxFlat.new()
	stil.bg_color = Color(0.10, 0.08, 0.07, 0.98)
	stil.set_corner_radius_all(6)
	stil.set_border_width_all(4)
	stil.border_color = Color("#f59e0b")
	stil.shadow_size = 22
	stil.content_margin_left = 24
	stil.content_margin_right = 24
	stil.content_margin_top = 20
	stil.content_margin_bottom = 20
	duraklat_paneli.add_theme_stylebox_override("panel", stil)
	arayuz_kapsayici.add_child(duraklat_paneli)

	var dikey = VBoxContainer.new()
	dikey.alignment = BoxContainer.ALIGNMENT_CENTER
	dikey.add_theme_constant_override("separation", 14)
	duraklat_paneli.add_child(dikey)

	var baslik = Label.new()
	baslik.text = "|| OYUN DURAKLATILDI"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 24)
	baslik.add_theme_color_override("font_color", Color("#fbbf24"))
	dikey.add_child(baslik)

	var devam_btn = Button.new()
	devam_btn.text = "> DEVAM ET"
	devam_btn.custom_minimum_size = Vector2(240, 44)
	devam_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	devam_btn.add_theme_font_size_override("font_size", 16)
	rpg_buton_stili(devam_btn, Color("#15803d"), Color("#86efac"))
	devam_btn.pressed.connect(duraklat_degistir)
	dikey.add_child(devam_btn)

	var yeniden_btn = Button.new()
	yeniden_btn.text = "TURU SIFIRLA"
	yeniden_btn.custom_minimum_size = Vector2(240, 44)
	yeniden_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	yeniden_btn.add_theme_font_size_override("font_size", 16)
	rpg_buton_stili(yeniden_btn, Color("#92400e"), Color("#fbbf24"))
	yeniden_btn.pressed.connect(func():
		duraklatildi = false
		duraklat_paneli.visible = false
		oyunu_baslat()
	)
	dikey.add_child(yeniden_btn)

	var menu_btn = Button.new()
	menu_btn.text = "ANA MENÜYE DÖN"
	menu_btn.custom_minimum_size = Vector2(240, 44)
	menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_btn.add_theme_font_size_override("font_size", 16)
	rpg_buton_stili(menu_btn, Color("#292524"), Color("#d6d3d1"))
	menu_btn.pressed.connect(ana_menuye_don)
	dikey.add_child(menu_btn)

func rehber_paneli_kur() -> void:
	rehber_paneli = PanelContainer.new()
	rehber_paneli.position = Vector2(270, 62)
	rehber_paneli.size = Vector2(740, 596)
	rehber_paneli.visible = false
	rehber_paneli.z_index = 60

	var stil = StyleBoxFlat.new()
	stil.bg_color = Color(0.09, 0.08, 0.07, 0.98)
	stil.set_corner_radius_all(6)
	stil.set_border_width_all(4)
	stil.border_color = Color("#fbbf24")
	stil.shadow_size = 20
	stil.content_margin_left = 24
	stil.content_margin_right = 24
	stil.content_margin_top = 16
	stil.content_margin_bottom = 16
	rehber_paneli.add_theme_stylebox_override("panel", stil)
	arayuz_kapsayici.add_child(rehber_paneli)

	var dikey = VBoxContainer.new()
	dikey.add_theme_constant_override("separation", 8)
	rehber_paneli.add_child(dikey)

	var baslik = Label.new()
	baslik.text = "MACERA REHBERİ, EŞYALAR & KULLANIM"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 21)
	baslik.add_theme_color_override("font_color", Color("#fbbf24"))
	dikey.add_child(baslik)

	var icerik = RichTextLabel.new()
	icerik.bbcode_enabled = true
	icerik.custom_minimum_size = Vector2(680, 476)
	icerik.add_theme_font_size_override("normal_font_size", 13)
	icerik.text = ""
	icerik.text += "[color=#fde68a][b]1) EŞYALAR NE İŞE YARAR? (Otomatik Savunma)[/b][/color]\n"
	icerik.text += "Tehlike Rününe bastığında çantandaki eşleşen eşya otomatik harcanıp hasarı önler:\n"
	icerik.text += "• [b]Halat[/b] -> Kırık Köprü   |  [b]Meşale[/b] -> Karanlık Mağara   |  [b]Su Matarası[/b] -> Orman Yangını\n"
	icerik.text += "• [b]Panzehir[/b] -> Zehirli Sarmaşık   |  [b]Çadır[/b] -> Şiddetli Fırtına   |  [b]Balta[/b] -> Devrilmiş Ağaç\n"
	icerik.text += "• [b]Eski Anahtar[/b] -> Kilitli Geçit   |  [b]Kürek[/b] -> Çamur Bataklığı   |  [b]Et[/b] -> Vahşi Ayı\n"
	icerik.text += "• [b]Şans Nalı[/b] -> Uğursuz Tuzak ve [color=#fbbf24][b]TÜM tehlikelerde tek seferlik joker[/b][/color] olarak çalışır!\n\n"
	icerik.text += "[color=#93c5fd][b]2) [+] EŞYA KULLAN BUTONU NASIL KULLANILIR?[/b][/color]\n"
	icerik.text += "Çantanda eşya varken zar atmadan önce [b][+] EŞYA KULLAN[/b] butonuna basarsan çantadaki ilk eşya harcanır:\n"
	icerik.text += "• Canın 3'ten azsa: [color=#4ade80][b]+1 Can[/b][/color] kazandırır.\n"
	icerik.text += "• Canın 3 (tam) ise: Bu tur zar adımına [color=#38bdf8][b]+2 Bonus Adım[/b][/color] ekler.\n\n"
	icerik.text += "[color=#fb923c][b]3) DİĞER MEKANİKLER & KISAYOLLAR[/b][/color]\n"
	icerik.text += "• [b]ZAR AT / RİSKLİ 2x:[/b] 2x zarda 7+ toplamda +2 adım, çift 1 gelirse 1 adım geri.\n"
	icerik.text += "• [b]Sancak & Portal & Kader:[/b] Sahipsiz bölgeyi alırsın, portal yön çevirir, kader taşı sürpriz etki verir.\n"
	icerik.text += "• [b]Kısayollar:[/b] [Space]/[Enter] Zar At  •  [Esc] Duraklat / Rehberi Kapat."
	dikey.add_child(icerik)

	var kapat_btn = Button.new()
	kapat_btn.text = "ANLADIM, DEVAM ET"
	kapat_btn.custom_minimum_size = Vector2(220, 38)
	kapat_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	kapat_btn.add_theme_font_size_override("font_size", 15)
	rpg_buton_stili(kapat_btn, Color("#15803d"), Color("#86efac"))
	kapat_btn.pressed.connect(func():
		efekt_sesi_cal(540.0, 1000)
		rehber_paneli.visible = false
	)
	dikey.add_child(kapat_btn)

func zafer_paneli_kur() -> void:
	zafer_paneli = PanelContainer.new()
	zafer_paneli.position = Vector2(360, 200)
	zafer_paneli.size = Vector2(560, 300)
	zafer_paneli.visible = false
	zafer_paneli.z_index = 70

	var stil = StyleBoxFlat.new()
	stil.bg_color = Color(0.11, 0.08, 0.05, 0.97)
	stil.set_corner_radius_all(6)
	stil.set_border_width_all(5)
	stil.border_color = Color("#fbbf24")
	stil.shadow_size = 24
	stil.content_margin_left = 24
	stil.content_margin_right = 24
	stil.content_margin_top = 20
	stil.content_margin_bottom = 20
	zafer_paneli.add_theme_stylebox_override("panel", stil)
	arayuz_kapsayici.add_child(zafer_paneli)

	var dikey = VBoxContainer.new()
	dikey.alignment = BoxContainer.ALIGNMENT_CENTER
	dikey.add_theme_constant_override("separation", 14)
	zafer_paneli.add_child(dikey)

	zafer_metni = Label.new()
	zafer_metni.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zafer_metni.add_theme_font_size_override("font_size", 24)
	zafer_metni.add_theme_color_override("font_color", Color("#fef08a"))
	zafer_metni.add_theme_color_override("font_outline_color", Color("#271306"))
	zafer_metni.add_theme_constant_override("outline_size", 5)
	dikey.add_child(zafer_metni)

	var tekrar_btn = Button.new()
	tekrar_btn.text = "YENİ MACERA BAŞLAT"
	tekrar_btn.custom_minimum_size = Vector2(250, 44)
	tekrar_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tekrar_btn.add_theme_font_size_override("font_size", 16)
	rpg_buton_stili(tekrar_btn, Color("#15803d"), Color("#86efac"))
	tekrar_btn.pressed.connect(oyunu_baslat)
	dikey.add_child(tekrar_btn)

	var ana_menu_btn = Button.new()
	ana_menu_btn.text = "ANA MENÜYE DÖN"
	ana_menu_btn.custom_minimum_size = Vector2(250, 40)
	ana_menu_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ana_menu_btn.add_theme_font_size_override("font_size", 15)
	rpg_buton_stili(ana_menu_btn, Color("#292524"), Color("#d6d3d1"))
	ana_menu_btn.pressed.connect(ana_menuye_don)
	dikey.add_child(ana_menu_btn)

var _filtre_1: float = 0.0
var _filtre_2: float = 0.0
var _ruzgar_faz: float = 0.0
var _nefes_zaman: float = 0.0

func _process(delta: float) -> void:
	if ses_oynatici and ses_oynatici.playing:
		var playback: AudioStreamGeneratorPlayback = ses_oynatici.get_stream_playback()
		var frames = playback.get_frames_available()
		for i in range(frames):
			_ruzgar_faz += 0.00015
			var ruzgar_mod = 0.65 + 0.35 * sin(_ruzgar_faz)
			var beyaz = randf_range(-1.0, 1.0)
			_filtre_1 = 0.92 * _filtre_1 + 0.08 * beyaz
			_filtre_2 = 0.985 * _filtre_2 + 0.015 * beyaz
			var ornek = (_filtre_1 * 0.45 + _filtre_2 * 0.55) * ruzgar_mod
			playback.push_frame(Vector2(ornek, ornek))

	if oyun_aktif and not duraklatildi and not islem_suruyor and not oyun_bitti and piyon_icerikleri.size() > siradaki_oyuncu:
		_nefes_zaman += delta * 5.5
		for i in range(piyon_icerikleri.size()):
			var icerik: Node2D = piyon_icerikleri[i]
			if i == siradaki_oyuncu:
				icerik.position.y = sin(_nefes_zaman) * 3.0 - 2.0
				icerik.z_index = 10
			else:
				icerik.position.y = 0.0
				icerik.z_index = 1

func efekt_sesi_cal(frekans: float, sure_ornek: int = 1800) -> void:
	if not ses_acik or not sfx_oynatici: return
	sfx_oynatici.play()
	var pb: AudioStreamGeneratorPlayback = sfx_oynatici.get_stream_playback()
	var faz = 0.0
	for i in range(sure_ornek):
		var zarf = 1.0 - (float(i) / float(sure_ornek))
		faz += (frekans * (1.0 + zarf * 0.5)) / 22050.0
		var dalga = (1.0 if fmod(faz, 1.0) < 0.5 else -1.0) * zarf * 0.35
		pb.push_frame(Vector2(dalga, dalga))

func rpg_buton_stili(buton: Button, arka_renk: Color, kenar_renk: Color) -> void:
	var normal = StyleBoxFlat.new()
	normal.bg_color = arka_renk
	normal.set_corner_radius_all(4)
	normal.set_border_width_all(3)
	normal.border_color = kenar_renk
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5

	var hover = normal.duplicate()
	hover.bg_color = arka_renk.lightened(0.18)
	hover.border_color = Color("#fde047")

	var pressed = normal.duplicate()
	pressed.bg_color = arka_renk.darkened(0.2)

	buton.add_theme_stylebox_override("normal", normal)
	buton.add_theme_stylebox_override("hover", hover)
	buton.add_theme_stylebox_override("pressed", pressed)
	buton.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	buton.add_theme_color_override("font_color", Color("#fef3c7"))

func lobi_ekrani_kur() -> void:
	lobi_karartma = ColorRect.new()
	lobi_karartma.color = Color(0.04, 0.05, 0.08, 0.68)
	lobi_karartma.size = Vector2(1280, 720)
	arayuz_kapsayici.add_child(lobi_karartma)

	lobi_paneli = PanelContainer.new()
	lobi_paneli.position = Vector2(280, 80)
	lobi_paneli.size = Vector2(720, 560)

	var stil = StyleBoxFlat.new()
	stil.bg_color = Color(0.11, 0.09, 0.08, 0.96)
	stil.set_corner_radius_all(6)
	stil.set_border_width_all(5)
	stil.border_color = Color("#b45309")
	stil.shadow_size = 18
	stil.content_margin_left = 28
	stil.content_margin_right = 28
	stil.content_margin_top = 20
	stil.content_margin_bottom = 20
	lobi_paneli.add_theme_stylebox_override("panel", stil)
	arayuz_kapsayici.add_child(lobi_paneli)

	var dikey = VBoxContainer.new()
	dikey.add_theme_constant_override("separation", 14)
	lobi_paneli.add_child(dikey)

	var baslik = Label.new()
	baslik.text = "PATIGO: KADİM ORMAN YOLU"
	baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	baslik.add_theme_font_size_override("font_size", 28)
	baslik.add_theme_color_override("font_color", Color("#fbbf24"))
	baslik.add_theme_color_override("font_outline_color", Color("#271306"))
	baslik.add_theme_constant_override("outline_size", 5)
	dikey.add_child(baslik)

	var alt_baslik = Label.new()
	alt_baslik.text = "Sınıflar, sancaklar, kader taşları ve riskli hamlelerle tapınağa ilk ulaş!"
	alt_baslik.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	alt_baslik.add_theme_font_size_override("font_size", 13)
	alt_baslik.add_theme_color_override("font_color", Color("#d6d3d1"))
	dikey.add_child(alt_baslik)

	var sayi_satiri = HBoxContainer.new()
	sayi_satiri.alignment = BoxContainer.ALIGNMENT_CENTER
	sayi_satiri.add_theme_constant_override("separation", 12)
	dikey.add_child(sayi_satiri)

	var sayi_etiket = Label.new()
	sayi_etiket.text = "Oyuncu Sayısı:"
	sayi_etiket.add_theme_font_size_override("font_size", 16)
	sayi_etiket.add_theme_color_override("font_color", Color("#fde68a"))
	sayi_satiri.add_child(sayi_etiket)

	var secici_kapsayici = VBoxContainer.new()
	secici_kapsayici.add_theme_constant_override("separation", 8)

	var sayi_butonlari: Array = []
	for s in [2, 3, 4]:
		var btn = Button.new()
		btn.text = str(s) + " Oyuncu"
		btn.custom_minimum_size = Vector2(115, 38)
		btn.add_theme_font_size_override("font_size", 15)
		sayi_butonlari.append(btn)
		btn.pressed.connect(func():
			oyuncu_sayisi = s
			efekt_sesi_cal(520.0, 1200)
			for b_idx in range(sayi_butonlari.size()):
				var aktif_mi = (b_idx + 2) == oyuncu_sayisi
				rpg_buton_stili(sayi_butonlari[b_idx], Color("#92400e") if aktif_mi else Color("#292524"), Color("#fbbf24") if aktif_mi else Color("#57534e"))
			karakter_satirlarini_yenile(secici_kapsayici)
		)
		sayi_satiri.add_child(btn)

	for b_idx in range(sayi_butonlari.size()):
		var aktif_mi = (b_idx + 2) == oyuncu_sayisi
		rpg_buton_stili(sayi_butonlari[b_idx], Color("#92400e") if aktif_mi else Color("#292524"), Color("#fbbf24") if aktif_mi else Color("#57534e"))

	dikey.add_child(secici_kapsayici)
	karakter_satirlarini_yenile(secici_kapsayici)

	var baslat_btn = Button.new()
	baslat_btn.text = "MACERAYI BAŞLAT"
	baslat_btn.custom_minimum_size = Vector2(290, 50)
	baslat_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	baslat_btn.add_theme_font_size_override("font_size", 19)
	rpg_buton_stili(baslat_btn, Color("#15803d"), Color("#86efac"))
	baslat_btn.pressed.connect(oyunu_baslat)
	dikey.add_child(baslat_btn)

func karakter_satirlarini_yenile(kapsayici: VBoxContainer) -> void:
	for cocuk in kapsayici.get_children():
		cocuk.queue_free()

	for p in range(oyuncu_sayisi):
		var kart = PanelContainer.new()
		var k_stil = StyleBoxFlat.new()
		k_stil.bg_color = Color("#1c1917")
		k_stil.set_corner_radius_all(4)
		k_stil.set_border_width_all(2)
		k_stil.border_color = Color("#44403c")
		k_stil.content_margin_left = 12
		k_stil.content_margin_right = 12
		k_stil.content_margin_top = 4
		k_stil.content_margin_bottom = 4
		kart.add_theme_stylebox_override("panel", k_stil)
		kapsayici.add_child(kart)

		var satir = HBoxContainer.new()
		satir.alignment = BoxContainer.ALIGNMENT_CENTER
		satir.add_theme_constant_override("separation", 12)
		kart.add_child(satir)

		var p_etiket = Label.new()
		p_etiket.text = "Oyuncu " + str(p + 1)
		p_etiket.custom_minimum_size = Vector2(85, 0)
		p_etiket.add_theme_font_size_override("font_size", 15)
		p_etiket.add_theme_color_override("font_color", Color("#e7e5e4"))
		satir.add_child(p_etiket)

		var k_idx = secilen_karakter_indexleri[p]
		var ikon = TextureRect.new()
		ikon.custom_minimum_size = Vector2(40, 40)
		ikon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		if ResourceLoader.exists(KARAKTERLER[k_idx]["yol"]):
			ikon.texture = load(KARAKTERLER[k_idx]["yol"])
		satir.add_child(ikon)

		var k_btn = Button.new()
		k_btn.text = "< " + KARAKTERLER[k_idx]["ad"] + " >"
		k_btn.custom_minimum_size = Vector2(155, 36)
		k_btn.add_theme_font_size_override("font_size", 14)
		rpg_buton_stili(k_btn, Color("#292524"), KARAKTERLER[k_idx]["renk"])
		k_btn.pressed.connect(func():
			secilen_karakter_indexleri[p] = (secilen_karakter_indexleri[p] + 1) % KARAKTERLER.size()
			efekt_sesi_cal(620.0, 1200)
			karakter_satirlarini_yenile(kapsayici)
		)
		satir.add_child(k_btn)

		var ozel_etiket = Label.new()
		ozel_etiket.text = KARAKTERLER[k_idx]["ozel"]
		ozel_etiket.custom_minimum_size = Vector2(210, 0)
		ozel_etiket.add_theme_font_size_override("font_size", 12)
		ozel_etiket.add_theme_color_override("font_color", Color("#fbbf24"))
		satir.add_child(ozel_etiket)

func oyunu_baslat() -> void:
	efekt_sesi_cal(780.0, 2400)
	lobi_karartma.visible = false
	lobi_paneli.visible = false
	duraklat_paneli.visible = false
	rehber_paneli.visible = false
	zafer_paneli.visible = false
	zar_butonu.visible = true
	riskli_zar_butonu.visible = true
	durum_yazisi.visible = true
	alt_bilgi_etiketi.visible = true
	esya_kullan_butonu.visible = true
	duraklat_butonu.visible = true
	yeniden_oyna_butonu.visible = false

	siradaki_oyuncu = 0
	tur_sayisi = 1
	yon = 1
	ek_zar_bonusu = 0
	islem_suruyor = false
	oyun_bitti = false
	oyun_aktif = true
	duraklatildi = false

	kamera_sifirla(0.15)
	haritayi_kur()
	oyunculari_kur()
	oyuncu_hud_olustur()
	hud_guncelle()
	alt_bilgi_guncelle()
	buton_durumlarini_guncelle()
	arayuzu_guncelle("Sıra: " + oyuncular[0]["ad"] + " | Yön: İleri ->")

func haritayi_kur() -> void:
	for c in kutucuklar_kapsayici.get_children():
		c.queue_free()
	kutular.clear()

	if not patika or not patika.curve:
		return

	var havuz: Array = []
	for i in range(18): havuz.append(0)
	for i in range(8):  havuz.append(1)
	for i in range(7):  havuz.append(2)
	for i in range(6):  havuz.append(3)
	for i in range(5):  havuz.append(5)
	havuz.shuffle()

	var uzunluk = patika.curve.get_baked_length()
	var havuz_index = 0
	var yarim = KUTU_BOYUTU * 0.5

	for i in range(TOPLAM_KUTU):
		var kutu = KUTUCUK_SAHNE.instantiate()
		kutucuklar_kapsayici.add_child(kutu)

		var oran = float(i) / float(TOPLAM_KUTU - 1)
		var konum = patika.curve.sample_baked(oran * uzunluk)
		kutu.position = patika.position + konum - Vector2(yarim, yarim)

		var secilen_tur = 0
		if i == int(TOPLAM_KUTU * 0.5) or i == TOPLAM_KUTU - 2:
			secilen_tur = 4
		elif i != 0 and i != TOPLAM_KUTU - 1 and havuz_index < havuz.size():
			secilen_tur = havuz[havuz_index]
			havuz_index += 1

		kutu.ayarla(i, secilen_tur)
		kutular.append(kutu)

func oyunculari_kur() -> void:
	for c in piyonlar_kapsayici.get_children():
		c.queue_free()
	oyuncular.clear()
	piyon_gorselleri.clear()
	piyon_icerikleri.clear()

	for i in range(oyuncu_sayisi):
		var k_veri = KARAKTERLER[secilen_karakter_indexleri[i]]
		var veri = {
			"id": i,
			"sinif": k_veri["ad"],
			"ad": "P" + str(i + 1) + " (" + k_veri["ad"] + ")",
			"renk": k_veri["renk"],
			"kutu_index": 0,
			"can": 3,
			"zirh_aktif": (k_veri["ad"] == "Şövalye"),
			"envanter": []
		}
		oyuncular.append(veri)

		var piyon_kok = Node2D.new()
		piyonlar_kapsayici.add_child(piyon_kok)

		var icerik = Node2D.new()
		piyon_kok.add_child(icerik)
		piyon_icerikleri.append(icerik)

		var cerceve = Panel.new()
		cerceve.position = Vector2(-16, -28)
		cerceve.size = Vector2(32, 32)
		var stil = StyleBoxFlat.new()
		stil.bg_color = Color("#111827")
		stil.set_corner_radius_all(5)
		stil.set_border_width_all(3)
		stil.border_color = k_veri["renk"]
		stil.shadow_size = 5
		stil.shadow_offset = Vector2(0, 3)
		cerceve.add_theme_stylebox_override("panel", stil)
		icerik.add_child(cerceve)

		var resim = TextureRect.new()
		resim.position = Vector2(3, 3)
		resim.size = Vector2(26, 26)
		resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		if ResourceLoader.exists(k_veri["yol"]):
			resim.texture = load(k_veri["yol"])
		cerceve.add_child(resim)

		piyon_gorselleri.append(piyon_kok)
		piyon_hedef_konumunu_ayarla(i, false)

func piyon_hedef_konumunu_ayarla(oyuncu_id: int, ziplayarak: bool = true) -> void:
	if kutular.is_empty():
		return
	var idx = oyuncular[oyuncu_id]["kutu_index"]
	var yarim = KUTU_BOYUTU * 0.5
	var kayma = Vector2((oyuncu_id - (oyuncu_sayisi - 1) * 0.5) * 7.5, 0)
	var hedef = kutular[idx].position + Vector2(yarim, yarim) + kayma
	var piyon: Node2D = piyon_gorselleri[oyuncu_id]

	if not ziplayarak:
		piyon.position = hedef
		return

	if abs(hedef.x - piyon.position.x) > 1.5:
		piyon.scale.x = -1.0 if hedef.x < piyon.position.x else 1.0

	efekt_sesi_cal(360.0 + idx * 4.0, 1400)
	var baslangic = piyon.position
	var tepe_noktasi = baslangic.lerp(hedef, 0.5) + Vector2(0, -30)

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(piyon, "position:x", hedef.x, 0.22).set_trans(Tween.TRANS_SINE)

	var y_tween = create_tween()
	y_tween.tween_property(piyon, "position:y", tepe_noktasi.y, 0.11).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	y_tween.tween_property(piyon, "position:y", hedef.y, 0.11).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

	var kutu_tween = create_tween()
	kutu_tween.tween_property(kutular[idx], "scale", Vector2(0.84, 0.84), 0.08)
	kutu_tween.tween_property(kutular[idx], "scale", Vector2(1.0, 1.0), 0.12)

	await y_tween.finished
	parcacik_patlat(hedef, Color("#a3e635"), 8)

func adim_adim_ilerle(oyuncu_id: int, adim_sayisi: int, adim_yonu: int) -> bool:
	var oyuncu = oyuncular[oyuncu_id]
	var hedef_bitis = (TOPLAM_KUTU - 1) if adim_yonu == 1 else 0
	for _a in range(adim_sayisi):
		if not oyun_aktif:
			return false
		if oyuncu["kutu_index"] == hedef_bitis:
			break
		oyuncu["kutu_index"] = clampi(oyuncu["kutu_index"] + adim_yonu, 0, TOPLAM_KUTU - 1)
		await piyon_hedef_konumunu_ayarla(oyuncu_id, true)
	return oyun_aktif

func hasar_ver(oyuncu: Dictionary, sebep_metni: String) -> void:
	var piyon_konum = piyon_gorselleri[oyuncu["id"]].position
	if oyuncu.get("zirh_aktif", false):
		oyuncu["zirh_aktif"] = false
		efekt_sesi_cal(700.0, 2000)
		parcacik_patlat(piyon_konum, Color("#60a5fa"), 20)
		kayan_bildirim(piyon_konum, "[ZIRH] BLOK", Color("#60a5fa"))
		arayuzu_guncelle("Şövalye zırhı hasarı blokladı! (" + sebep_metni + ")")
		return

	oyuncu["can"] -= 1
	parcacik_patlat(piyon_konum, Color("#ef4444"), 22)
	kayan_bildirim(piyon_konum, "-1 CAN", Color("#f87171"))
	ekran_sarsintisi()
	arayuzu_guncelle("! " + sebep_metni + " (-1 Can)")
	if oyuncu["can"] <= 0:
		hud_guncelle()
		await get_tree().create_timer(1.0).timeout
		oyuncuyu_sifirla(oyuncu)

func zar_animasyon_paneli_kur() -> void:
	zar_gorseli = PanelContainer.new()
	zar_gorseli.position = Vector2(595, 300)
	zar_gorseli.size = Vector2(90, 90)
	zar_gorseli.pivot_offset = Vector2(45, 45)
	zar_gorseli.visible = false

	var stil = StyleBoxFlat.new()
	stil.bg_color = Color("#fef3c7")
	stil.set_corner_radius_all(8)
	stil.set_border_width_all(4)
	stil.border_color = Color("#92400e")
	stil.shadow_size = 10
	zar_gorseli.add_theme_stylebox_override("panel", stil)

	zar_etiketi = Label.new()
	zar_etiketi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zar_etiketi.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	zar_etiketi.add_theme_font_size_override("font_size", 38)
	zar_etiketi.add_theme_color_override("font_color", Color("#451a03"))
	zar_gorseli.add_child(zar_etiketi)
	arayuz_kapsayici.add_child(zar_gorseli)

func zar_animasyonu_oynat(riskli: bool = false) -> Dictionary:
	zar_gorseli.visible = true
	zar_gorseli.scale = Vector2(0.3, 0.3)
	var t = create_tween()
	t.tween_property(zar_gorseli, "scale", Vector2(1.1, 1.1), 0.15).set_trans(Tween.TRANS_BACK)
	t.tween_property(zar_gorseli, "scale", Vector2(1.0, 1.0), 0.08)

	var z1 = 1
	var z2 = 0
	for i in range(10):
		z1 = randi_range(1, 6)
		if riskli:
			z2 = randi_range(1, 6)
			zar_etiketi.text = str(z1 + z2)
		else:
			zar_etiketi.text = str(z1)
		zar_gorseli.rotation_degrees = randf_range(-16, 16)
		efekt_sesi_cal(480.0 + i * 35.0, 700)
		await get_tree().create_timer(0.05 + i * 0.012).timeout

	zar_gorseli.rotation_degrees = 0
	efekt_sesi_cal(880.0, 1800)
	await get_tree().create_timer(0.45).timeout
	zar_gorseli.visible = false
	return {"z1": z1, "z2": z2}

func ekran_sarsintisi() -> void:
	efekt_sesi_cal(130.0, 3500)
	var orijinal = position
	var t = create_tween()
	for i in range(6):
		t.tween_property(self, "position", orijinal + Vector2(randf_range(-9, 9), randf_range(-9, 9)), 0.04)
	t.tween_property(self, "position", orijinal, 0.04)

func durum_yazisi_duzenle() -> void:
	durum_yazisi.position = Vector2(250, 14)
	durum_yazisi.size = Vector2(780, 42)
	durum_yazisi.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	durum_yazisi.add_theme_font_size_override("font_size", 20)
	durum_yazisi.add_theme_color_override("font_color", Color("#fef3c7"))
	durum_yazisi.add_theme_color_override("font_outline_color", Color("#1c1917"))
	durum_yazisi.add_theme_constant_override("outline_size", 5)

func alt_bilgi_kur() -> void:
	alt_bilgi_etiketi = Label.new()
	alt_bilgi_etiketi.position = Vector2(16, 688)
	alt_bilgi_etiketi.size = Vector2(680, 24)
	alt_bilgi_etiketi.add_theme_font_size_override("font_size", 12)
	alt_bilgi_etiketi.add_theme_color_override("font_color", Color("#fde68a"))
	alt_bilgi_etiketi.add_theme_color_override("font_outline_color", Color("#090d16"))
	alt_bilgi_etiketi.add_theme_constant_override("outline_size", 3)
	arayuz_kapsayici.add_child(alt_bilgi_etiketi)

func alt_bilgi_guncelle() -> void:
	if not alt_bilgi_etiketi or oyuncular.is_empty(): return
	var sancak_sayisi = 0
	for k in kutular:
		if k.sahip_id != -1:
			sancak_sayisi += 1
	var lider = oyuncular[0]
	var en_iyi_mesafe = (TOPLAM_KUTU - 1 - lider["kutu_index"]) if yon == 1 else lider["kutu_index"]
	for o in oyuncular:
		var m = (TOPLAM_KUTU - 1 - o["kutu_index"]) if yon == 1 else o["kutu_index"]
		if m < en_iyi_mesafe:
			en_iyi_mesafe = m
			lider = o
	var yon_adi = "İleri" if yon == 1 else "Ters"
	var son_kutu = TOPLAM_KUTU - 1
	alt_bilgi_etiketi.text = "Tur: " + str(tur_sayisi) + " | Sancak: " + str(sancak_sayisi) + " | Yön: " + yon_adi + " | Lider: " + lider["ad"] + " (" + str(en_iyi_mesafe) + "/" + str(son_kutu) + ")"

func zar_butonu_duzenle() -> void:
	zar_butonu.position = Vector2(1148, 662)
	zar_butonu.size = Vector2(116, 42)
	zar_butonu.text = "ZAR AT"
	zar_butonu.add_theme_font_size_override("font_size", 15)
	zar_butonu.add_theme_color_override("font_color", Color("#fef3c7"))
	zar_butonu.add_theme_color_override("font_outline_color", Color("#271306"))
	zar_butonu.add_theme_constant_override("outline_size", 4)
	rpg_buton_stili(zar_butonu, Color(0.24, 0.13, 0.06, 0.94), Color("#f59e0b"))

func riskli_zar_butonu_kur() -> void:
	riskli_zar_butonu = Button.new()
	riskli_zar_butonu.position = Vector2(1018, 662)
	riskli_zar_butonu.size = Vector2(122, 42)
	riskli_zar_butonu.text = "RİSKLİ 2x"
	riskli_zar_butonu.add_theme_font_size_override("font_size", 13)
	rpg_buton_stili(riskli_zar_butonu, Color("#7c2d12"), Color("#fb923c"))
	riskli_zar_butonu.pressed.connect(func(): _zar_at_islemi(true))
	arayuz_kapsayici.add_child(riskli_zar_butonu)

func esya_butonu_kur() -> void:
	esya_kullan_butonu = Button.new()
	esya_kullan_butonu.position = Vector2(874, 662)
	esya_kullan_butonu.size = Vector2(136, 42)
	esya_kullan_butonu.text = "[+] EŞYA KULLAN"
	esya_kullan_butonu.add_theme_font_size_override("font_size", 13)
	rpg_buton_stili(esya_kullan_butonu, Color("#1e3a8a"), Color("#93c5fd"))
	esya_kullan_butonu.pressed.connect(_on_esya_kullan_pressed)
	arayuz_kapsayici.add_child(esya_kullan_butonu)

func yeniden_oyna_butonu_kur() -> void:
	yeniden_oyna_butonu = Button.new()
	yeniden_oyna_butonu.position = Vector2(540, 66)
	yeniden_oyna_butonu.size = Vector2(200, 40)
	yeniden_oyna_butonu.text = "YENİDEN OYNA"
	yeniden_oyna_butonu.add_theme_font_size_override("font_size", 15)
	rpg_buton_stili(yeniden_oyna_butonu, Color("#92400e"), Color("#fbbf24"))
	yeniden_oyna_butonu.pressed.connect(oyunu_baslat)
	arayuz_kapsayici.add_child(yeniden_oyna_butonu)

func buton_durumlarini_guncelle() -> void:
	if not oyun_aktif or oyun_bitti or islem_suruyor or duraklatildi or oyuncular.is_empty():
		esya_kullan_butonu.disabled = true
		zar_butonu.disabled = true
		riskli_zar_butonu.disabled = true
		return
	zar_butonu.disabled = false
	riskli_zar_butonu.disabled = false
	var aktif = oyuncular[siradaki_oyuncu]
	esya_kullan_butonu.disabled = aktif["envanter"].is_empty()

func _on_esya_kullan_pressed() -> void:
	if not oyun_aktif or islem_suruyor or oyun_bitti or duraklatildi: return
	var oyuncu = oyuncular[siradaki_oyuncu]
	if oyuncu["envanter"].is_empty(): return

	var harcanan_id = oyuncu["envanter"].pop_front()
	var esya_adi = esya_isimleri[harcanan_id]
	var piyon_konum = piyon_gorselleri[oyuncu["id"]].position

	if oyuncu["can"] < 3:
		oyuncu["can"] += 1
		efekt_sesi_cal(680.0, 2000)
		parcacik_patlat(piyon_konum, Color("#4ade80"), 18)
		kayan_bildirim(piyon_konum, "+1 CAN", Color("#4ade80"))
		arayuzu_guncelle("[" + esya_adi + "] harcandı: " + oyuncu["ad"] + " +1 Can kazandı!")
	else:
		ek_zar_bonusu += 2
		efekt_sesi_cal(820.0, 2000)
		parcacik_patlat(piyon_konum, Color("#38bdf8"), 18)
		kayan_bildirim(piyon_konum, "+2 ZAR", Color("#38bdf8"))
		arayuzu_guncelle("[" + esya_adi + "] harcandı: Bu tur zarın +2 bonus aldı!")

	hud_guncelle()
	buton_durumlarini_guncelle()

func piksel_kalp_uret(dolu: bool) -> ImageTexture:
	var img = Image.create(9, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var sekil = [
		"011000110",
		"122101221",
		"132212221",
		"122222221",
		"012222210",
		"001222100",
		"000121000",
		"000010000"
	]
	var kenar = Color("#18181b")
	var ana = Color("#ef4444") if dolu else Color("#3f3f46")
	var parlak = Color("#fca5a5") if dolu else Color("#52525b")
	for y in range(8):
		for x in range(9):
			var c = sekil[y][x]
			if c == "1": img.set_pixel(x, y, kenar)
			elif c == "2": img.set_pixel(x, y, ana)
			elif c == "3": img.set_pixel(x, y, parlak)
	return ImageTexture.create_from_image(img)

func oyuncu_hud_olustur() -> void:
	if hud_kapsayici:
		hud_kapsayici.queue_free()
	oyuncu_kartlari.clear()
	oyuncu_kalp_kutulari.clear()

	hud_kapsayici = VBoxContainer.new()
	hud_kapsayici.position = Vector2(16, 16)
	hud_kapsayici.add_theme_constant_override("separation", 6)
	arayuz_kapsayici.add_child(hud_kapsayici)

	for i in range(oyuncu_sayisi):
		var kart = PanelContainer.new()
		kart.custom_minimum_size = Vector2(245, 58)
		var stil = StyleBoxFlat.new()
		stil.bg_color = Color(0.08, 0.07, 0.10, 0.88)
		stil.set_corner_radius_all(6)
		stil.set_border_width_all(2)
		stil.border_color = oyuncular[i]["renk"]
		stil.content_margin_left = 8
		stil.content_margin_right = 8
		stil.content_margin_top = 4
		stil.content_margin_bottom = 4
		kart.add_theme_stylebox_override("panel", stil)

		var ic_dikey = VBoxContainer.new()
		ic_dikey.add_theme_constant_override("separation", 2)
		kart.add_child(ic_dikey)

		var ust_satir = HBoxContainer.new()
		ust_satir.add_theme_constant_override("separation", 6)
		ic_dikey.add_child(ust_satir)

		var ad_etiket = Label.new()
		ad_etiket.add_theme_font_size_override("font_size", 11)
		ad_etiket.add_theme_color_override("font_color", Color("#f8fafc"))
		ust_satir.add_child(ad_etiket)

		var kalp_satiri = HBoxContainer.new()
		kalp_satiri.add_theme_constant_override("separation", 3)
		ust_satir.add_child(kalp_satiri)

		var kalpler_dizisi: Array = []
		for k in range(3):
			var k_resim = TextureRect.new()
			k_resim.custom_minimum_size = Vector2(14, 12)
			k_resim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			k_resim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			k_resim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			kalp_satiri.add_child(k_resim)
			kalpler_dizisi.append(k_resim)

		var canta_etiket = Label.new()
		canta_etiket.add_theme_font_size_override("font_size", 11)
		canta_etiket.add_theme_color_override("font_color", Color("#cbd5e1"))
		ic_dikey.add_child(canta_etiket)

		hud_kapsayici.add_child(kart)
		oyuncu_kartlari.append({"ad": ad_etiket, "canta": canta_etiket})
		oyuncu_kalp_kutulari.append(kalpler_dizisi)

func hud_guncelle() -> void:
	for i in range(oyuncu_sayisi):
		var o = oyuncular[i]
		var zirh_ikon = "[ZIRH] " if o.get("zirh_aktif", false) else ""
		var esyalar = "Boş"
		if o["envanter"].size() > 0:
			var adlar: Array = []
			for e_id in o["envanter"]:
				adlar.append(esya_isimleri[e_id])
			esyalar = ", ".join(adlar)
		var aktif = ">> " if i == siradaki_oyuncu else ""
		oyuncu_kartlari[i]["ad"].text = aktif + o["ad"] + " " + zirh_ikon
		oyuncu_kartlari[i]["canta"].text = "Çanta: " + esyalar
		for k in range(3):
			oyuncu_kalp_kutulari[i][k].texture = piksel_kalp_uret(k < o["can"])

func karsilasma_kontrol(aktif_oyuncu: Dictionary) -> void:
	var rakipler: Array = []
	for o in oyuncular:
		if o["id"] != aktif_oyuncu["id"] and o["kutu_index"] == aktif_oyuncu["kutu_index"]:
			rakipler.append(o)
	if rakipler.is_empty():
		return

	var piyon_konum = piyon_gorselleri[aktif_oyuncu["id"]].position
	efekt_sesi_cal(560.0, 1500)
	parcacik_patlat(piyon_konum, Color("#fb923c"), 18)
	kayan_bildirim(piyon_konum, "ÇARPIŞMA!", Color("#fb923c"))

	var rakip: Dictionary = rakipler[0]
	var mevcut_kutu = kutular[aktif_oyuncu["kutu_index"]]
	if mevcut_kutu.sahip_id != -1 and mevcut_kutu.sahip_id != aktif_oyuncu["id"]:
		mevcut_kutu.sahiplen(aktif_oyuncu["id"], aktif_oyuncu["renk"])
		kayan_bildirim(piyon_konum, "SANCAK KAPILDI", aktif_oyuncu["renk"].lightened(0.3))
		arayuzu_guncelle(aktif_oyuncu["ad"] + ", " + rakip["ad"] + " ile çarpışıp sancağı kaptı!")
	else:
		var geri_yon = -yon
		rakip["kutu_index"] = clampi(rakip["kutu_index"] + geri_yon * 2, 0, TOPLAM_KUTU - 1)
		await piyon_hedef_konumunu_ayarla(rakip["id"], true)
		kayan_bildirim(piyon_gorselleri[rakip["id"]].position, "-2 ADIM", Color("#fb923c"))
		arayuzu_guncelle(aktif_oyuncu["ad"] + " çarpışmada " + rakip["ad"] + "'ı 2 kare itti!")

	await get_tree().create_timer(0.85).timeout

func zaferi_kutla(oyuncu: Dictionary) -> void:
	oyun_bitti = true
	kamera_sifirla()
	hud_guncelle()
	alt_bilgi_guncelle()
	buton_durumlarini_guncelle()
	yeniden_oyna_butonu.visible = true
	efekt_sesi_cal(980.0, 5000)
	parcacik_patlat(piyon_gorselleri[oyuncu["id"]].position, Color("#fbbf24"), 32)
	arayuzu_guncelle("TEBRİKLER! " + oyuncu["ad"] + " OYUNU KAZANDI!")
	zafer_metni.text = "ZAFER!\n" + oyuncu["ad"] + "\nKadim Tapınağa Ulaştı!"
	zafer_paneli.visible = true

func _zar_at_islemi(riskli: bool) -> void:
	if not oyun_aktif or islem_suruyor or oyun_bitti or duraklatildi: return
	islem_suruyor = true
	buton_durumlarini_guncelle()

	var oyuncu = oyuncular[siradaki_oyuncu]
	var zar_veri = await zar_animasyonu_oynat(riskli)
	if not oyun_aktif:
		islem_suruyor = false
		return

	var hareket_yonu = yon
	var toplam_adim = 0
	var aciklama = ""

	if riskli:
		var z1 = zar_veri["z1"]
		var z2 = zar_veri["z2"]
		var toplam = z1 + z2
		if z1 == 1 and z2 == 1:
			hareket_yonu = -yon
			toplam_adim = 1
			kayan_bildirim(piyon_gorselleri[oyuncu["id"]].position, "ÇİFT 1 (-1)", Color("#f87171"))
			aciklama = oyuncu["ad"] + " çift 1 attı! 1 adım geri düştü!"
		else:
			var bonus = 2 if toplam >= 7 else 0
			var okcu_b = 1 if oyuncu["sinif"] == "Okçu" else 0
			toplam_adim = toplam + bonus + okcu_b + ek_zar_bonusu
			ek_zar_bonusu = 0
			aciklama = oyuncu["ad"] + " 2x zar (" + str(z1) + "+" + str(z2) + "=" + str(toplam) + ")"
			if bonus > 0: aciklama += " +2 şans"
			if okcu_b > 0: aciklama += " +1 Okçu"
			aciklama += " -> " + str(toplam_adim) + " adım!"
	else:
		var ham_zar = zar_veri["z1"]
		var okcu_bonusu = 1 if oyuncu["sinif"] == "Okçu" else 0
		toplam_adim = ham_zar + okcu_bonusu + ek_zar_bonusu
		ek_zar_bonusu = 0
		aciklama = oyuncu["ad"] + " zar: " + str(ham_zar)
		if okcu_bonusu > 0: aciklama += " (+1 Okçu)"
		aciklama += " -> " + str(toplam_adim) + " adım!"

	arayuzu_guncelle(aciklama)
	var devam = await adim_adim_ilerle(siradaki_oyuncu, toplam_adim, hareket_yonu)
	if not devam:
		islem_suruyor = false
		return

	var bitis_kutusu = (TOPLAM_KUTU - 1) if hareket_yonu == 1 else 0
	if oyuncu["kutu_index"] == bitis_kutusu:
		zaferi_kutla(oyuncu)
		islem_suruyor = false
		return

	await karsilasma_kontrol(oyuncu)
	if not oyun_aktif:
		islem_suruyor = false
		return

	await kutu_etkisini_uygula(oyuncu)
	kamera_sifirla()

	if not oyun_aktif:
		islem_suruyor = false
		return

	if not oyun_bitti:
		siradaki_oyuncu = (siradaki_oyuncu + 1) % oyuncu_sayisi
		if siradaki_oyuncu == 0:
			tur_sayisi += 1
		hud_guncelle()
		alt_bilgi_guncelle()
		var siradaki = oyuncular[siradaki_oyuncu]
		var yon_metni = "İleri ->" if yon == 1 else "TERS <-"
		arayuzu_guncelle("Sıra: " + siradaki["ad"] + " | Yön: " + yon_metni)
		islem_suruyor = false
		buton_durumlarini_guncelle()

func kutu_etkisini_uygula(oyuncu: Dictionary) -> void:
	var kutu = kutular[oyuncu["kutu_index"]]
	var piyon_konum = piyon_gorselleri[oyuncu["id"]].position
	match kutu.tur:
		1:
			var esya_id = randi_range(0, 9)
			if oyuncu["envanter"].size() < 3:
				oyuncu["envanter"].append(esya_id)
				efekt_sesi_cal(740.0, 2200)
				parcacik_patlat(piyon_konum, Color("#fbbf24"), 24 if oyuncu["sinif"] == "Büyücü" else 18)
				kayan_bildirim(piyon_konum, "+" + esya_isimleri[esya_id], Color("#fbbf24"))
				arayuzu_guncelle(oyuncu["ad"] + " sandıktan [" + esya_isimleri[esya_id] + "] buldu!")
			else:
				kayan_bildirim(piyon_konum, "ÇANTA DOLU", Color("#e7e5e4"))
				arayuzu_guncelle(oyuncu["ad"] + " çantası dolu (Max 3 eşya)!")
			hud_guncelle()
			await get_tree().create_timer(1.0).timeout

		2:
			kamera_odakla(piyon_konum, 1.10, 0.2)
			var tehlike_id = randi_range(0, 9)
			if tehlike_id in oyuncu["envanter"]:
				oyuncu["envanter"].erase(tehlike_id)
				efekt_sesi_cal(660.0, 2000)
				parcacik_patlat(piyon_konum, Color("#38bdf8"), 16)
				kayan_bildirim(piyon_konum, "SAVUŞTURULDU", Color("#38bdf8"))
				arayuzu_guncelle(oyuncu["ad"] + " tehlikeyi [" + esya_isimleri[tehlike_id] + "] ile atlattı!")
			elif 9 in oyuncu["envanter"]:
				oyuncu["envanter"].erase(9)
				efekt_sesi_cal(660.0, 2000)
				parcacik_patlat(piyon_konum, Color("#fbbf24"), 16)
				kayan_bildirim(piyon_konum, "ŞANS NALI", Color("#fbbf24"))
				arayuzu_guncelle(oyuncu["ad"] + " tehlikeyi [Şans Nalı] ile savuşturdu!")
			else:
				await hasar_ver(oyuncu, "TEHLİKE: " + tehlike_isimleri[tehlike_id])
			hud_guncelle()
			await get_tree().create_timer(1.1).timeout

		3:
			if kutu.sahip_id == -1:
				kutu.sahiplen(oyuncu["id"], oyuncu["renk"])
				efekt_sesi_cal(600.0, 1800)
				parcacik_patlat(piyon_konum, oyuncu["renk"], 18)
				kayan_bildirim(piyon_konum, "SANCAK ALINDI", oyuncu["renk"].lightened(0.3))
				arayuzu_guncelle(oyuncu["ad"] + " bu bölgeyi ele geçirdi!")
			elif kutu.sahip_id != oyuncu["id"]:
				if oyuncu["sinif"] == "Haydut" and randf() < 0.5:
					efekt_sesi_cal(760.0, 1600)
					parcacik_patlat(piyon_konum, Color("#facc15"), 16)
					kayan_bildirim(piyon_konum, "KAÇIŞ!", Color("#facc15"))
					arayuzu_guncelle("Haydut çevikliğiyle rakip bölgesinden ceza almadan geçti!")
				else:
					kamera_odakla(piyon_konum, 1.08, 0.2)
					await hasar_ver(oyuncu, oyuncu["ad"] + " rakip bölgesine bastı")
			hud_guncelle()
			await get_tree().create_timer(1.0).timeout

		4:
			kamera_odakla(piyon_konum, 1.12, 0.2)
			yon *= -1
			parcacik_patlat(piyon_konum, Color("#c084fc"), 24)
			kayan_bildirim(piyon_konum, "YÖN DEĞİŞTİ", Color("#d8b4fe"))
			ekran_sarsintisi()
			var yeni_yon = "İleri -> (Hedef: " + str(TOPLAM_KUTU - 1) + ")" if yon == 1 else "TERS <- (Hedef: 0)"
			arayuzu_guncelle("DÜNYA TERSİNE DÖNDÜ! Yeni yön: " + yeni_yon)
			await get_tree().create_timer(1.3).timeout

		5:
			kamera_odakla(piyon_konum, 1.12, 0.2)
			var kader = randi_range(0, 3)
			efekt_sesi_cal(840.0, 2200)
			parcacik_patlat(piyon_konum, Color("#f472b6"), 24)
			match kader:
				0:
					kayan_bildirim(piyon_konum, "+3 LÜTUF", Color("#f472b6"))
					arayuzu_guncelle("Kader Taşı: " + oyuncu["ad"] + " +3 adım rüzgarı yakaladı!")
					await adim_adim_ilerle(oyuncu["id"], 3, yon)
					var bitis_k = (TOPLAM_KUTU - 1) if yon == 1 else 0
					if oyuncu["kutu_index"] == bitis_k:
						zaferi_kutla(oyuncu)
						return
				1:
					if oyuncu["can"] < 3:
						oyuncu["can"] += 1
						kayan_bildirim(piyon_konum, "+1 CAN", Color("#4ade80"))
						arayuzu_guncelle("Kader Taşı: Şifalı pınar " + oyuncu["ad"] + "'a +1 Can verdi!")
					else:
						ek_zar_bonusu += 2
						kayan_bildirim(piyon_konum, "+2 ZAR", Color("#38bdf8"))
						arayuzu_guncelle("Kader Taşı: " + oyuncu["ad"] + " sıradaki zarına +2 bonus aldı!")
				2:
					var hedef_kutu = null
					for k in kutular:
						if k.tur == 3 and k.sahip_id != oyuncu["id"]:
							hedef_kutu = k
							break
					if hedef_kutu:
						hedef_kutu.sahiplen(oyuncu["id"], oyuncu["renk"])
						kayan_bildirim(piyon_konum, "BASKIN!", Color("#fbbf24"))
						arayuzu_guncelle("Kader Taşı: " + oyuncu["ad"] + " uzaktaki bir sancağı ele geçirdi!")
					else:
						kayan_bildirim(piyon_konum, "KADER", Color("#f472b6"))
						arayuzu_guncelle("Kader Taşı parladı ama ele geçirilecek rakip sancağı bulunamadı.")
				3:
					var geride_rakip = null
					for o in oyuncular:
						if o["id"] != oyuncu["id"]:
							if geride_rakip == null or abs(o["kutu_index"] - oyuncu["kutu_index"]) < abs(geride_rakip["kutu_index"] - oyuncu["kutu_index"]):
								geride_rakip = o
					if geride_rakip:
						geride_rakip["kutu_index"] = clampi(geride_rakip["kutu_index"] - yon * 2, 0, TOPLAM_KUTU - 1)
						await piyon_hedef_konumunu_ayarla(geride_rakip["id"], true)
						kayan_bildirim(piyon_gorselleri[geride_rakip["id"]].position, "-2 İTİLDİ", Color("#c084fc"))
						arayuzu_guncelle("Kader Taşı: Gölge dalgası " + geride_rakip["ad"] + "'ı 2 kare geriye itti!")
			hud_guncelle()
			await get_tree().create_timer(1.1).timeout

func oyuncuyu_sifirla(oyuncu: Dictionary) -> void:
	oyuncu["can"] = 3
	oyuncu["zirh_aktif"] = (oyuncu["sinif"] == "Şövalye")
	oyuncu["envanter"].clear()
	oyuncu["kutu_index"] = 0 if yon == 1 else (TOPLAM_KUTU - 1)
	piyon_hedef_konumunu_ayarla(oyuncu["id"], false)
	hud_guncelle()
	arayuzu_guncelle(oyuncu["ad"] + " canı bitti ve başlangıca döndü!")

func arayuzu_guncelle(metin: String) -> void:
	durum_yazisi.text = metin
