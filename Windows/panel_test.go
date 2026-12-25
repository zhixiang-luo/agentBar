package main

import (
	"os"
	"strings"
	"testing"
	"time"
)

func TestLanguagePreference(t *testing.T) {
	root := t.TempDir()
	t.Setenv("APPDATA", root)
	t.Setenv("HOME", root)
	t.Setenv("XDG_CONFIG_HOME", root)
	if loadLanguage() != "zh-Hans" {
		t.Fatal("first launch language")
	}
	for _, lang := range languages {
		if err := saveLanguage(lang); err != nil || loadLanguage() != lang {
			t.Fatalf("save %s: %v", lang, err)
		}
	}
	path, err := languageFile()
	if err != nil || !strings.HasPrefix(path, root) {
		t.Fatal("invalid configuration path")
	}
	if err = os.WriteFile(path, []byte("x"), 0600); err != nil || loadLanguage() != "zh-Hans" {
		t.Fatal("invalid language fallback")
	}
}

func TestExpiredAndMissing(t *testing.T) {
	now := time.Now()
	r := Reading{Windows: []Window{{"5h", 88, now}, {"week", 0, now.Add(time.Hour)}, {"model\n\u202e", 99.9, time.Time{}}}}
	for _, lang := range languages {
		rows := panelRows(lang, codex, r, now)
		if len(rows) != 4 || strings.Contains(rows[1], "88%") || !strings.Contains(rows[1], translate(lang, "pending")) || !strings.Contains(rows[2], "0%") || !strings.Contains(rows[3], ">99%") || strings.ContainsAny(rows[3], "\n\u202e") {
			t.Fatal(lang, rows)
		}
		if !strings.Contains(panelRows(lang, claude, Reading{}, now)[0], translate(lang, "pending")) {
			t.Fatal("empty")
		}
	}
	if retryAllowed(Reading{Status: "login"}, false) || !retryAllowed(Reading{Status: "login"}, true) || !retryAllowed(Reading{Status: "error"}, false) {
		t.Fatal("pause/retry")
	}
}

func TestLimitRounding(t *testing.T) {
	if percent(0.5) != "<1%" || percent(99.5) != ">99%" || percent(0) != "0%" || percent(100) != "100%" {
		t.Fatal("fraction rounded to exact endpoint")
	}
}
