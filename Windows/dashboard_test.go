package main

import (
	"math"
	"strings"
	"testing"
	"time"
)

func TestEmbeddedTrayIcon(t *testing.T) {
	if brand == nil || brand.Bounds().Dx() != 64 || brand.Bounds().Dy() != 64 {
		t.Fatal("expected the transparent 64 px brand icon")
	}
	var opaque, ink, clear int
	for y := 0; y < 64; y++ {
		for x := 0; x < 64; x++ {
			r, g, b, a := brand.At(x, y).RGBA()
			if a == 0 {
				clear++
			}
			if a > 60000 {
				opaque++
				if r+g+b < 3*30000 {
					ink++
				}
			}
		}
	}
	if clear < 800 || opaque < 2600 || ink < 120 || ink > 700 {
		t.Fatalf("damaged tray icon: %d transparent, %d opaque, %d dark", clear, opaque, ink)
	}
}

func sampleDashboard(scale float64) dashboard {
	s := &surface{scale: scale}
	s.width, s.height = s.px(panelWidth+margin), s.px(panelHeight+margin)
	s.pixels = make([]uint32, s.width*s.height)
	return dashboard{surface: s, lang: "zh-Hans"}
}
func sampleReadings(now time.Time) [providerCount]Reading {
	var readings [providerCount]Reading
	for id := range readings {
		readings[id] = Reading{Updated: now, Windows: []Window{{"5h", 74, now.Add(153 * time.Minute)}, {"week", 38, now.Add(126 * time.Hour)}}}
	}
	return readings
}
func hasLabel(v *dashboard, s string) bool {
	for _, label := range v.labels {
		if label.value == s {
			return true
		}
	}
	return false
}
func TestDashboardLayout(t *testing.T) {
	now := time.Now()
	rs := sampleReadings(now)
	for _, scale := range []float64{.875, 1, 1.25, 1.5, 2} {
		d := sampleDashboard(scale)
		d.dark = scale > 1
		d.frame(rs, now)
		if d.hit(100, 102) != menuDetails || d.hit(140, 255) != menuDetails+claude || d.hit(224, 449) != menuDetails+antigravity || d.hit(68, 518) != chooseLanguage || d.hit(320, 518) != menuExit || d.hit(307, 31) != menuRefresh || d.hit(346, 31) != panelSettings || d.hit(380, 545) != 0 {
			t.Fatal("actions", scale)
		}
		if !hasLabel(&d, "74%") || !hasLabel(&d, "38%") || !hasLabel(&d, "2 小时 33 分后重置") {
			t.Fatal("summary", scale)
		}
		if d.pixels[0] != 0 || d.pixels[d.px(100)*d.width+d.px(280)]>>24 != 255 {
			t.Fatal("outer shadow / interior alpha", scale)
		}
		d.move(1)
		if d.focus != menuRefresh {
			t.Fatal("keyboard start")
		}
		d.move(-1)
		if d.focus != menuExit {
			t.Fatal("keyboard wrap")
		}
		d.navigate(chooseLanguage)
		d.frame(rs, now)
		for i, language := range languages {
			if d.hit(70, 92+float64(i)*41) != menuLanguage+i || !hasLabel(&d, translate(language, "native")) {
				t.Fatal("missing language", language)
			}
		}
		d.navigate(menuDetails + claude)
		d.frame(rs, now)
		if d.hit(101, 510) != menuHook || d.hit(24, 32) != goBack {
			t.Fatal("details")
		}
	}
}

func TestDashboardUnavailableAndExtras(t *testing.T) {
	now := time.Now()
	rs := sampleReadings(now)
	rs[claude] = Reading{Status: "setup"}
	rs[codex] = Reading{Windows: []Window{{"5h", 99, now}, {"week", math.NaN(), now.Add(time.Hour)}}}
	rs[antigravity].Windows = append(rs[antigravity].Windows, Window{"Claude / GPT · 5h", 1, time.Time{}}, Window{"Claude / GPT · week", 0, time.Time{}}, Window{"Gemini 4 Argon · week", 9, time.Time{}})
	d := sampleDashboard(1)
	d.frame(rs, now)
	if hasLabel(&d, "99%") || !hasLabel(&d, d.tr("pending")) || !hasLabel(&d, d.tr("install")) || !hasLabel(&d, d.tr("models")) {
		t.Fatal("pending or extra limit state")
	}
	d.navigate(menuDetails + antigravity)
	d.frame(rs, now)
	if !hasLabel(&d, "Claude / GPT · 周额度") || !hasLabel(&d, "0%") || d.hit(340, 517) != pageNext {
		t.Fatal("extra model display")
	}
	d.offset = detailCount
	d.frame(rs, now)
	if !hasLabel(&d, "Gemini 4 Argon · 周额度") || d.hit(45, 517) != pagePrev {
		t.Fatal("page 2")
	}
	rs[antigravity].Windows = nil
	d.frame(rs, now)
	if d.offset != 0 || !hasLabel(&d, d.tr("pending")) {
		t.Fatal("out-of-date page")
	}
}
func TestDashboardCountdown(t *testing.T) {
	now := time.Now()
	if countdown("en", now, now) != "" || countdown("en", now, time.Time{}) != "" {
		t.Error("expired or missing reset")
	}
	for _, lang := range languages {
		for _, duration := range []time.Duration{time.Second, 55 * time.Minute, 5 * time.Hour, 167 * time.Hour} {
			if text := countdown(lang, now, now.Add(duration)); text == "" || strings.Contains(text, "%!") {
				t.Fatal(lang, text)
			}
		}
	}
}
func BenchmarkPanelFrame(b *testing.B) {
	d := sampleDashboard(1.5)
	now := time.Now()
	rs := sampleReadings(now)
	b.ResetTimer()
	for i := 0; i < b.N; i++ {
		d.frame(rs, now)
	}
}
func TestDashboardQuotaGroupsAndWarnings(t *testing.T) {
	now := time.Now()
	rs := sampleReadings(now)
	rs[antigravity].Windows = []Window{{"5h", 98, time.Time{}}, {"Claude · week", 8, time.Time{}}, {"Gemini 4 Argon · month", 20, time.Time{}}}
	d := sampleDashboard(1)
	d.frame(rs, now)
	if hasLabel(&d, "8%") || !hasLabel(&d, d.tr("models")) {
		t.Fatal("mixed allowance families on the same card")
	}
	d.navigate(menuDetails + antigravity)
	d.frame(rs, now)
	var warning bool
	for _, l := range d.labels {
		if l.value == "8%" {
			warning = l.color == d.p.alert
		}
	}
	if !warning || !hasLabel(&d, d.tr("noReset")) {
		t.Fatal("missing warning or unknown reset")
	}
	rs[antigravity].Windows = rs[antigravity].Windows[1:]
	d.navigate(0)
	d.frame(rs, now)
	if !hasLabel(&d, "Claude  +") || !hasLabel(&d, "8%") || hasLabel(&d, "20%") {
		t.Fatal("extra model summary")
	}
	if c, _ := d.quotaColors(claude, "stale", 0); c != d.p.muted {
		t.Fatal("cached readings must stay muted")
	}
	if c, _ := d.quotaColors(codex, "", 10); c != d.p.alert {
		t.Fatal("10% threshold")
	}
}
func TestDashboardKeyboardAndSetup(t *testing.T) {
	now := time.Now()
	rs := [providerCount]Reading{{Status: "missing"}, {Status: "setup"}, {Status: "login"}}
	d := sampleDashboard(1)
	d.fallback = true
	for _, page := range []int{0, chooseLanguage, menuDetails, menuDetails + claude, menuDetails + antigravity} {
		d.navigate(page)
		d.frame(rs, now)
		seen := map[int]bool{}
		for range d.targets {
			d.move(1)
			if d.focus == 0 || seen[d.focus] {
				t.Fatalf("keyboard loop in page %d", page)
			}
			seen[d.focus] = true
		}
		if page == menuDetails+claude && (!hasLabel(&d, d.tr("claudeConnect")) || !seen[menuHook]) {
			t.Fatal("missing instructions")
		}
		if page == menuDetails+antigravity && (!hasLabel(&d, "agy login") || !seen[retryAction]) {
			t.Fatal("missing retry")
		}
	}
}
