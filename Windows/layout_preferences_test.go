package main

import (
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func isolatedLayoutFile(t *testing.T) string {
	t.Helper()
	root := t.TempDir()
	for _, key := range []string{"APPDATA", "HOME", "XDG_CONFIG_HOME"} {
		t.Setenv(key, root)
	}
	name, err := layoutFile()
	if err != nil || !strings.HasPrefix(name, root+string(os.PathSeparator)) ||
		filepath.Base(name) != "layout.txt" || filepath.Base(filepath.Dir(name)) != "agentBar" {
		t.Fatalf("unexpected layout location: %q, %v", name, err)
	}
	return name
}

func TestLayoutPreference(t *testing.T) {
	name := isolatedLayoutFile(t)
	if loadLayout() != dualColumn || loadLanguage() != "zh-Hans" {
		t.Fatal("first launch should use two-column cards in Simplified Chinese")
	}
	// A language-only profile from an earlier release must survive the upgrade.
	if err := saveLanguage("ja"); err != nil {
		t.Fatal(err)
	}
	if loadLayout() != dualColumn || loadLanguage() != "ja" {
		t.Fatal("unexpected settings after upgrade")
	}
	if err := saveLayout(compactList); err != nil {
		t.Fatal(err)
	}
	if data, err := os.ReadFile(name); err != nil || string(data) != "compactList\n" || loadLanguage() != "ja" {
		t.Fatalf("compact layout did not persist independently: %q, %v", data, err)
	}
	if err := saveLanguage("en"); err != nil || loadLayout() != compactList {
		t.Fatalf("language switch affected layout: %v", err)
	}
	if err := saveLayout("unknown"); !errors.Is(err, os.ErrInvalid) || loadLayout() != compactList {
		t.Fatal("invalid layout replaced a saved choice")
	}
	if err := saveLayout(dualColumn); err != nil || loadLayout() != dualColumn || loadLanguage() != "en" {
		t.Fatalf("switch back to cards: %v", err)
	}
	for _, damaged := range []string{"", "futureMode", "compactList\x00", "compactList\ndualColumn"} {
		if err := os.WriteFile(name, []byte(damaged), 0600); err != nil {
			t.Fatal(err)
		}
		if loadLayout() != dualColumn || loadLanguage() != "en" {
			t.Errorf("invalid layout %q affected defaults or language", damaged)
		}
	}
}

func TestLayoutSaveFailure(t *testing.T) {
	name := isolatedLayoutFile(t)
	if err := os.MkdirAll(name, 0700); err != nil {
		t.Fatal(err)
	}
	if err := saveLayout(compactList); err == nil || loadLayout() != dualColumn {
		t.Fatal("unwritable layout path should fail and fall back to cards")
	}
	files, err := os.ReadDir(filepath.Dir(name))
	if err != nil || len(files) != 1 || !files[0].IsDir() {
		t.Fatalf("failed save left temporary files: %v, %v", files, err)
	}
}

func TestLayoutTranslations(t *testing.T) {
	for _, key := range strings.Fields("settings panelLayout dualColumn compactList layoutError compact5h compactWeek compactMonth shortHourMin shortDayHour shortMinute") {
		if _, ok := trayStrings[key]; !ok {
			t.Fatalf("missing key %q", key)
		}
	}
	for _, lang := range languages {
		if translate(lang, string(dualColumn)) == translate(lang, string(compactList)) {
			t.Errorf("indistinguishable layout choices for %s", lang)
		}
		for key, args := range map[string][]any{"shortHourMin": {23, 59}, "shortDayHour": {30, 23}, "shortMinute": {59}} {
			text := fmt.Sprintf(translate(lang, key), args...)
			if strings.Contains(text, "%!") {
				t.Errorf("invalid %s countdown in %s: %s", key, lang, text)
			}
		}
	}
}
