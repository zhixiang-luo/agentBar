package main

import (
	"math"
	"time"
)

const (
	compactRowHeight = 110
	compactHeight    = cardTop + providerCount*compactRowHeight + 54
	settingsHeight   = 292
)

func (d *dashboard) pageHeight() float64 {
	switch {
	case d.page == panelSettings:
		return settingsHeight
	case d.page == 0 && d.layout == compactList:
		return compactHeight
	default:
		return panelHeight
	}
}

// The parent has already dropped expired windows and selected one model
// family. Keep the period, meter, percentage and countdown in fixed columns.
func (d *dashboard) compactRows(id int, status string, rows []Window, now time.Time, top float64) {
	for i, row := range rows {
		y := top + 55 + float64(i)*28
		if len(rows) == 1 {
			y += 14
		}
		label := row.Label
		switch label {
		case "5h":
			label = "compact5h"
		case "week":
			label = "compactWeek"
		case "month":
			label = "compactMonth"
		}
		text := resetCountdown(d.lang, now, row.Reset, true)
		if text == "" {
			text = d.tr("noReset")
		}
		tint, valueColor := d.quotaColors(id, status, row.Remaining)
		d.label(box{30, y - 12, 53, 24}, safeLabel(d.tr(label)), 13, 500, d.p.body, left)
		d.bar(89, y-2.5, 81, 5, row.Remaining, tint)
		d.label(box{174, y - 13, 48, 26}, percent(row.Remaining), 17, 600, valueColor, right)
		d.label(box{229, y - 12, 123, 24}, text, 12, 400, d.p.muted, right)
	}
}

func (d *dashboard) settingsButton(x float64) {
	b := box{x - 17, 14, 34, 34}
	c := d.p.body
	if d.action(b, panelSettings) {
		d.round(b, 10, d.p.hover)
		c = d.p.accent
	}
	const y = 31.
	// Draw the gear as a single outline so it stays crisp at fractional DPI.
	const teeth = 8
	var prevX, prevY float64
	for i := 0; i <= teeth*4; i++ {
		a := (float64(i) - .5) * math.Pi / (2 * teeth)
		r := 6.4
		if i%4 < 2 {
			r = 8.25
		}
		xx, yy := x+r*math.Cos(a), y+r*math.Sin(a)
		if i > 0 {
			d.line(prevX, prevY, xx, yy, 1.5, c)
		}
		prevX, prevY = xx, yy
	}
	d.arc(x, y, 2.6, 2.6, 0, 2*math.Pi, 1.5, c)
}

func layoutForAction(id int) panelLayout {
	if id == menuCompact {
		return compactList
	}
	return dualColumn
}

func (d *dashboard) settings() {
	d.heading(d.tr("settings"))
	d.label(box{23, 59, 336, 25}, d.tr("panelLayout"), 13, 600, d.p.body, left)
	for i, id := range []int{menuDual, menuCompact} {
		b := box{float64(12 + i*184), 92, 174, 144}
		selected := (id == menuCompact) == (d.layout == compactList)
		hover := d.action(b, id)
		d.tile(b, selected || hover)
		title := d.p.title
		if selected {
			title = d.p.accent
			d.round(b, 16, title)
			d.round(b.inset(1.5), 14.5, d.p.card)
		}
		d.preview(b.x+19, b.y+17, id == menuCompact)
		if selected {
			x, y := b.x+b.w-19, b.y+19
			d.round(box{x - 11, y - 11, 22, 22}, 11, d.p.card)
			d.round(box{x - 9, y - 9, 18, 18}, 9, d.p.accent)
			d.path(1.65, d.p.card, x-3.8, y, x-1, y+2.8, x+4, y-2.8)
		}
		d.label(box{b.x + 7, b.y + 101, b.w - 14, 31}, d.tr(string(layoutForAction(id))), 14, 600, title, center)
	}
	d.footerBack()
}

// Miniatures use shapes, not real readings or account information.
func (d *dashboard) preview(x, y float64, compact bool) {
	d.round(box{x, y, 136, 79}, 8, d.p.canvas)
	line := mix(d.p.card, d.p.body, .42)
	for i, tint := range d.p.providers {
		top := y + 8 + float64(i)*22
		if compact {
			if i == 0 {
				d.round(box{x + 7, y + 6, 122, 67}, 6, d.p.card)
			} else {
				d.round(box{x + 13, top - 1, 110, 1}, .5, d.p.line)
			}
			d.round(box{x + 14, top + 6, 7, 7}, 3.5, tint)
			d.round(box{x + 25, top + 8, 20, 3}, 1.5, line)
			d.bar(x+51, top+8, 43, 3, float64(72-i*15), tint)
			d.round(box{x + 101, top + 7, 20, 4}, 2, line)
		} else {
			d.round(box{x + 7, top - 1, 122, 19}, 5, d.p.card)
			d.round(box{x + 13, top + 5, 7, 7}, 3.5, tint)
			for col := 0; col < 2; col++ {
				base := x + 26 + float64(col)*51
				d.round(box{base, top + 3, 14, 4}, 2, line)
				d.bar(base, top+11, 43, 3, float64(78-(i+col)%3*19), tint)
			}
		}
	}
}
