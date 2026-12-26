package main

import (
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"time"
	"unicode"
)

const (
	codex = iota
	claude
	antigravity
	providerCount
)

type panelLayout string

const (
	dualColumn  panelLayout = "dualColumn"
	compactList panelLayout = "compactList"
)

func preferenceFile(filename string) (string, error) {
	root, err := os.UserConfigDir()
	if err != nil {
		return "", err
	}
	return filepath.Join(root, "agentBar", filename), nil
}

func languageFile() (string, error) {
	return preferenceFile("language.txt")
}

func layoutFile() (string, error) {
	return preferenceFile("layout.txt")
}

func loadLayout() panelLayout {
	name, err := layoutFile()
	if err == nil {
		if b, err := os.ReadFile(name); err == nil && panelLayout(strings.TrimSpace(string(b))) == compactList {
			return compactList
		}
	}
	return dualColumn
}

func saveLayout(value panelLayout) error {
	if value != dualColumn && value != compactList {
		return os.ErrInvalid
	}
	name, err := layoutFile()
	if err != nil {
		return err
	}
	return savePreference(name, string(value))
}

func loadLanguage() string {
	name, err := languageFile()
	if err == nil {
		if b, err := os.ReadFile(name); err == nil {
			lang := strings.TrimSpace(string(b))
			if slices.Contains(languages, lang) {
				return lang
			}
		}
	}
	return languages[0]
}

func saveLanguage(value string) error {
	name, err := languageFile()
	if err != nil {
		return err
	}
	if !slices.Contains(languages, value) {
		return os.ErrInvalid
	}
	return savePreference(name, value)
}

// Keep each preference in a separate file, replacing it only after the write
// succeeds. Switching layouts must never rewrite a user's language choice.
func savePreference(name, value string) error {
	if err := os.MkdirAll(filepath.Dir(name), 0700); err != nil {
		return err
	}
	f, err := os.CreateTemp(filepath.Dir(name), filepath.Base(name)+"-")
	if err != nil {
		return err
	}
	defer os.Remove(f.Name())
	_, err = f.WriteString(value + "\n")
	closeErr := f.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(f.Name(), name)
}

func providerName(lang string, id int) string {
	return [providerCount]string{"Codex", "Claude Code", translate(lang, "antigravity")}[id]
}

func safeLabel(s string) string {
	s = strings.Map(func(c rune) rune {
		if unicode.IsControl(c) || unicode.Is(unicode.Cf, c) {
			return -1
		}
		return c
	}, s)
	r := []rune(s)
	if len(r) > 50 {
		return string(r[:49]) + "…"
	}
	return s
}

func percent(p float64) string {
	switch {
	case p > 0 && p <= 0.5:
		return "<1%"
	case p >= 99.5 && p < 100:
		return ">99%"
	}
	return fmt.Sprintf("%.0f%%", p)
}

// The read time is distinct from the refresh time. Never imply that an expired
// or absent limit reset to 100%.
func panelRows(lang string, id int, r Reading, now time.Time) []string {
	tr := func(key string) string { return translate(lang, key) }
	header := providerName(lang, id)
	if r.Status != "" {
		header += "  ·  " + tr(r.Status)
	}
	if !r.Updated.IsZero() {
		header += "  ·  " + tr("updated") + " " + r.Updated.Local().Format("01/02 15:04")
	}
	rows := []string{header}
	for _, w := range r.Windows {
		if !(w.Remaining >= 0 && w.Remaining <= 100) {
			continue
		}
		label := safeLabel(tr(w.Label))
		if !w.Reset.IsZero() && !w.Reset.After(now) {
			rows = append(rows, "    "+label+"   "+tr("pending"))
			continue
		}
		text := "    " + label + "   " + tr("remaining") + " " + percent(w.Remaining)
		if !w.Reset.IsZero() {
			text += "     " + tr("reset") + " " + w.Reset.Local().Format("01/02 15:04")
		}
		rows = append(rows, text)
	}
	if len(rows) == 1 && r.Status == "" {
		rows[0] += "  ·  " + tr("pending")
	}
	return rows
}

func retryAllowed(last Reading, manual bool) bool {
	return manual || last.Status != "login"
}
