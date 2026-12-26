package main

import (
	"math"
	"strings"
	"testing"
	"time"
)

func TestSwitchLayoutAndNavigate(t *testing.T) {
	now := time.Now()
	rs := sampleReadings(now)
	for _, scale := range []float64{.875, 1, 1.25, 1.5, 2} {
		d := sampleDashboard(scale)
		d.frame(rs, now)
		if d.pageHeight() != panelHeight || d.hit(346, 31) != panelSettings {
			t.Fatal("default layout or settings button")
		}
		d.move(1)
		d.move(1)
		if d.focus != panelSettings {
			t.Fatal("gear must follow refresh in tab order")
		}
		d.navigate(d.focus)
		d.frame(rs, now)
		if d.pageHeight() >= compactHeight || d.hit(30, 31) != goBack ||
			d.hit(95, 155) != menuDual || d.hit(275, 155) != menuCompact ||
			d.hit(190, 265) != footerAction {
			t.Fatal("settings actions", scale)
		}
		for _, id := range []int{goBack, menuDual, menuCompact, footerAction, goBack} {
			d.move(1)
			if d.focus != id {
				t.Fatalf("settings focus %d, want %d", d.focus, id)
			}
		}
		d.layout = layoutForAction(d.hit(275, 155))
		d.navigate(0)
		d.frame(rs, now)
		if d.pageHeight() != compactHeight || compactHeight >= panelHeight ||
			d.hit(100, 106) != menuDetails || d.hit(100, 216) != menuDetails+claude ||
			d.hit(100, 341) != menuDetails+antigravity || d.hit(65, 418) != chooseLanguage ||
			d.hit(334, 416) != menuExit || d.hit(65, 518) != 0 {
			t.Fatal("compact bounds or actions", scale)
		}
		for _, page := range []int{chooseLanguage, menuDetails + claude, menuDetails + antigravity} {
			d.navigate(page)
			d.frame(rs, now)
			if d.pageHeight() != panelHeight || d.hit(30, 31) != goBack {
				t.Fatal("full-height child page", page)
			}
			d.navigate(0)
			d.frame(rs, now)
			if d.pageHeight() != compactHeight || d.focus != 0 {
				t.Fatal("back to compact", page)
			}
			for _, px := range d.pixels[d.px(d.pageHeight()+margin)*d.width:] {
				if px != 0 {
					t.Fatal("previous page visible below the compact footer", scale)
				}
			}
		}
	}
}

func TestLayoutControlsAndLabels(t *testing.T) {
	d := sampleDashboard(1)
	now := time.Now()
	rs := sampleReadings(now)
	for _, lang := range languages {
		d.lang = lang
		for _, standalone := range []bool{false, true} {
			d.layout, d.dark, d.fallback, d.busy = compactList, standalone, standalone, standalone
			d.navigate(0)
			d.hover = panelSettings
			d.frame(rs, now)
			if !hasLabel(&d, d.tr("settings")) || !hasLabel(&d, "74%") || !hasLabel(&d, "38%") ||
				!hasLabel(&d, d.tr("compact5h")) || !hasLabel(&d, d.tr("compactWeek")) {
				t.Fatal("compact summary", lang)
			}
			if standalone && (d.hit(346, 31) != minimize || d.hit(307, 31) != panelSettings || d.hit(268, 31) != 0) {
				t.Fatal("standalone controls during refresh")
			}
			for _, page := range []int{0, panelSettings} {
				d.navigate(page)
				d.frame(rs, now)
				if page == panelSettings && (!hasLabel(&d, d.tr("panelLayout")) ||
					!hasLabel(&d, d.tr("dualColumn")) || !hasLabel(&d, d.tr("compactList"))) {
					t.Fatal("settings labels", lang)
				}
				inside := func(b box) bool {
					return b.x >= 0 && b.x+b.w <= panelWidth && b.y >= 0 && b.y+b.h <= d.pageHeight()
				}
				for _, a := range d.targets {
					if !inside(a.box) || d.hit(a.x+a.w/2, a.y+a.h/2) != a.id {
						t.Fatal("unreachable control", lang, a)
					}
				}
				for _, label := range d.labels {
					if !inside(label.box) || strings.Contains(label.value, "%!") {
						t.Fatal("invalid caption", lang, label)
					}
				}
			}
		}
	}
}

func TestCompactReadingStates(t *testing.T) {
	now := time.Now()
	rs := sampleReadings(now)
	rs[codex] = Reading{Windows: []Window{{"5h", 91, now}, {"week", math.NaN(), now.Add(time.Hour)}}}
	rs[claude] = Reading{Status: "setup"}
	rs[antigravity] = Reading{Windows: []Window{{"Gemini · month", 10, time.Time{}}, {"Claude · week", 22, now.Add(time.Hour)}}}
	d := sampleDashboard(1)
	d.layout = compactList
	d.frame(rs, now)
	if hasLabel(&d, "91%") || hasLabel(&d, "22%") || !hasLabel(&d, d.tr("pending")) ||
		!hasLabel(&d, d.tr("install")) || !hasLabel(&d, d.tr("compactMonth")) || !hasLabel(&d, d.tr("noReset")) {
		t.Fatal("invalid, unconfigured or mixed-model readings")
	}
	for _, status := range []string{"", "stale"} {
		rs[codex].Status, rs[antigravity].Status = "login", status
		d.frame(rs, now)
		if !hasLabel(&d, d.tr("login")) || !hasLabel(&d, "10%") {
			t.Fatal("login or valid quota missing")
		}
		for _, label := range d.labels {
			if label.value == "10%" && (label.color == d.p.alert) != (status == "") {
				t.Fatal("only fresh, low quotas should be highlighted")
			}
		}
	}
}
