package main

import (
	"runtime"
	"testing"
	"time"
)

// Exercise native GDI text masks at both common Windows scaling steps and
// a high-density display. These tests never query a user's CLI or cache.
func TestNativeDashboard(t *testing.T) {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	now := time.Now()
	rs := sampleReadings(now)
	rs[codex].Windows[0].Remaining = 100
	rs[claude].Windows[1].Remaining = 99.8
	rs[antigravity].Windows = append(rs[antigravity].Windows, Window{"Claude / GPT · week", 8, time.Time{}})
	for _, scale := range []float64{1, 1.25, 1.5, 2} {
		var b buffer
		if !b.create(scale) {
			t.Fatal("create DIB", scale)
		}
		d := dashboard{surface: &b.surface, dark: scale == 1.5}
		for _, code := range languages {
			d.lang, d.layout, d.fallback = code, dualColumn, false
			d.navigate(0)
			d.frame(rs, now)
			if !d.text(code) {
				t.Fatal("draw", code, scale)
			}
			// The wordmark must contain text pixels, with a transparent margin.
			var count int
			for y := d.px(11); y < d.px(50); y++ {
				for _, px := range d.pixels[y*d.width+d.px(62) : y*d.width+d.px(158)] {
					if ink(px&0xffffff) != d.p.canvas {
						count++
					}
					if px>>24 != 255 {
						t.Fatal("unexpected transparent text")
					}
				}
			}
			if count < 80 || d.pixels[0] != 0 {
				t.Fatalf("incomplete panel at %.2fx, %s", scale, code)
			}
			for _, page := range []int{panelSettings, 0, panelSettings} {
				if page == 0 {
					d.layout, d.fallback = compactList, true
				}
				d.navigate(page)
				d.frame(rs, now)
				if !d.text(code) {
					t.Fatalf("draw page %d for %s, %s, %.2fx", page, d.layout, code, scale)
				}
			}
		}
		b.close()
	}
}

func TestNativeLayoutMenu(t *testing.T) {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	isolatedLayoutFile(t)
	a := &trayApp{language: "en", layout: loadLayout()}
	for _, id := range []uintptr{menuCompact, menuDual} {
		a.command(id, false)
		if want := layoutForAction(int(id)); a.layout != want || loadLayout() != want || a.language != "en" {
			t.Fatal("layout command did not persist independently", id)
		}
		menu := a.buildMenu(false)
		if menu == 0 {
			t.Fatal("create menu")
		}
		defer destroyMenu.Call(menu)
		for _, option := range []uintptr{menuCompact, menuDual} {
			state, _, _ := user32.NewProc("GetMenuState").Call(menu, option, 0)
			if uint32(state) == ^uint32(0) || (state&checked != 0) != (id == option) {
				t.Fatalf("layout %d, option %d has invalid menu state %#x", id, option, state)
			}
		}
	}
}
