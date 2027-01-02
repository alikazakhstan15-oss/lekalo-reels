class_name I18n
## Ключи интерфейса — русские строки. Здесь английский словарь.
const EN := {}

static func install() -> void:
	var t := Translation.new()
	t.locale = "en"
	for k: String in EN: t.add_message(k, EN[k])
	TranslationServer.add_translation(t)
