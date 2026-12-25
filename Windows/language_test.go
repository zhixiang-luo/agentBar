package main

import (
	"strings"
	"testing"
	"unicode/utf8"
)

func TestTrayTranslations(t *testing.T) {
	if got := strings.Join(languages, ","); got != "zh-Hans,zh-Hant,en,ja,ko,es,fr,de,pt-BR,ru" {
		t.Fatalf("unexpected language order: %q", got)
	}
	keys := strings.Fields(`native menu language refresh refreshing quit install uninstall installConfirm
        uninstallConfirm hookError saved saveError login missing error pending update setup stale
        5h week day month remaining reset updated antigravity`)
	for _, key := range keys {
		if _, ok := trayStrings[key]; !ok {
			t.Errorf("missing tray key %q", key)
		}
	}
	for key, row := range trayStrings {
		for i, language := range languages {
			text := row[i]
			if strings.TrimSpace(text) == "" || !utf8.ValidString(text) || strings.ContainsRune(text, 0) {
				t.Errorf("%s: invalid text for %q", language, key)
			}
			if got := translate(language, key); got != text {
				t.Errorf("%s: %q returned %q, want %q", language, key, got, text)
			}
		}
	}
}

func TestTrayLanguageFallback(t *testing.T) {
	for _, code := range []string{"", "unknown", "zh-Hans"} {
		if got := translate(code, "refresh"); got != "立即刷新" {
			t.Errorf("default language for %q returned %q", code, got)
		}
	}
	if translate("zh-Hant", "native") != "繁體中文" || translate("en", "antigravity") != "Antigravity" {
		t.Error("unexpected language or provider name")
	}
	if got := translate("de", "unknown-key"); got != "unknown-key" {
		t.Errorf("unknown key returned %q", got)
	}
}

func TestModelQuotaLabels(t *testing.T) {
	for _, language := range languages {
		for _, suffix := range []string{"5h", "week", "day", "month"} {
			for _, name := range []string{"Claude", "Gemini 4 Argon", "quit", "Custom · week", "模型{0}"} {
				prefix := name + " · "
				want := prefix + translate(language, suffix)
				if got := translate(language, prefix+suffix); got != want {
					t.Errorf("%s: got %q, want %q", language, got, want)
				}
			}
		}
		for _, value := range []string{"Claude · refresh", "Gemini 4 Argon · custom", "Model · 5h · beta"} {
			if got := translate(language, value); got != value {
				t.Errorf("%s: changed model label %q to %q", language, value, got)
			}
		}
	}
}
