package main

import (
	"fmt"
	"math"
	"strings"
	"time"
)

const (
	panelWidth     = 382
	panelHeight    = 546
	margin         = 18
	cardHeight     = 136
	cardStep       = 146
	cardTop        = 62
	footerY        = 498
	detailCount    = 4
	menuRefresh    = 1
	menuHook       = 2
	menuExit       = 3
	chooseLanguage = 4
	goBack         = 5
	pagePrev       = 6
	pageNext       = 7
	minimize       = 8
	footerAction   = 9
	retryAction    = 21
	menuLanguage   = 10
	panelSettings  = 22
	menuDual       = 23
	menuCompact    = 24
	menuDetails    = 100
)

type palette struct {
	canvas, card, line, title, body, muted, hover, accent, alert, selected ink
	providers                                                              [providerCount]ink
}

var day = palette{
	canvas: 0xf4f6f8, card: 0xffffff, line: 0xe2e6ea, title: 0x14212d, body: 0x475464,
	muted: 0x637284, hover: 0xe7ebf0, accent: 0x09755f, alert: 0xc33835, selected: 0xe4f6f0,
	providers: [providerCount]ink{0x0aab87, 0xe17650, 0x4b7df1},
}
var night = palette{
	canvas: 0x171a20, card: 0x232730, line: 0x303741, title: 0xf3f6fa, body: 0xc7d0dc,
	muted: 0xa3afbf, hover: 0x343944, accent: 0x63ddbc, alert: 0xff998d, selected: 0x203f3b,
	providers: [providerCount]ink{0x36c8a7, 0xf19369, 0x75a3ff},
}

type target struct {
	box
	id int
}
type dashboard struct {
	lang                            string
	layout                          panelLayout
	dark, fallback, busy, connected bool
	page, offset, hover, focus      int
	targets                         []target
	p                               palette
	*surface
}

func (d *dashboard) tr(key string) string { return translate(d.lang, key) }
func (d *dashboard) selected(id int) bool { return id == d.hover || id == d.focus }
func (d *dashboard) action(b box, id int) bool {
	d.targets = append(d.targets, target{b, id})
	return d.selected(id)
}
func (d *dashboard) hit(x, y float64) int {
	for _, t := range d.targets {
		if t.contains(x, y) {
			return t.id
		}
	}
	return 0
}
func (d *dashboard) move(delta int) {
	n := len(d.targets)
	if n == 0 {
		return
	}
	i := -1
	for j, t := range d.targets {
		if d.focus == t.id {
			i = j
			break
		}
	}
	if i < 0 && delta < 0 {
		i = 0
	}
	d.focus = d.targets[((i+delta)%n+n)%n].id
	d.hover = 0
}
func (d *dashboard) navigate(page int) {
	d.page, d.offset, d.focus, d.hover = page, 0, 0, 0
}
func activeWindows(r Reading, now time.Time) []Window {
	var ws []Window
	for _, w := range r.Windows {
		if w.Remaining >= 0 && w.Remaining <= 100 && (w.Reset.IsZero() || w.Reset.After(now)) {
			ws = append(ws, w)
		}
	}
	return ws
}
func countdown(lang string, now, reset time.Time) string {
	return resetCountdown(lang, now, reset, false)
}
func resetCountdown(lang string, now, reset time.Time, short bool) string {
	if reset.IsZero() || !reset.After(now) {
		return ""
	}
	day, hour, minute := "dayHour", "hourMin", "minute"
	if short {
		day, hour, minute = "shortDayHour", "shortHourMin", "shortMinute"
	}
	m := int(math.Ceil(reset.Sub(now).Minutes()))
	switch {
	case m >= 1440:
		return fmt.Sprintf(translate(lang, day), m/1440, m%1440/60)
	case m >= 60:
		return fmt.Sprintf(translate(lang, hour), m/60, m%60)
	default:
		return fmt.Sprintf(translate(lang, minute), m)
	}
}
func (d *dashboard) frame(readings [providerCount]Reading, now time.Time) {
	d.targets = d.targets[:0]
	d.labels = d.labels[:0]
	clear(d.pixels)
	d.p = day
	if d.dark {
		d.p = night
	}
	body := box{0, 0, panelWidth, d.pageHeight()}
	d.shadow(body.h)
	d.round(body, 21, mix(d.p.canvas, d.p.body, .22))
	d.round(body.inset(1), 20, d.p.canvas)

	switch {
	case d.page == panelSettings:
		d.settings()
	case d.page == chooseLanguage:
		d.picker()
	case d.page >= menuDetails && d.page < menuDetails+providerCount:
		id := d.page - menuDetails
		d.detail(id, readings[id], now)
	default:
		d.home(readings, now)
	}
	// Keyboard focus must remain visible independent of the accent colors.
	if d.focus != 0 {
		for _, t := range d.targets {
			if t.id == d.focus {
				d.round(box{t.x + 2, t.y + t.h/2 - 8, 3, 16}, 1.5, d.p.accent)
				break
			}
		}
	}
}
func (d *dashboard) provider(id int, x, y float64) {
	c := d.p.providers[id]
	switch id {
	case codex:
		d.round(box{x - 12, y - 12, 24, 24}, 7, d.p.title)
		d.path(1.9, d.p.card, x-6, y-4, x-2, y, x-6, y+4)
		d.line(x+.5, y+4, x+6, y+4, 1.9, d.p.card)
	case claude:
		for i := 0; i < 12; i++ {
			a := (float64(i) + .32) * math.Pi / 6
			r := 11.0 - float64((i*7)%3)*.65
			d.line(x+math.Cos(a), y+math.Sin(a), x+math.Cos(a)*r, y+math.Sin(a)*r, 2.8, c)
		}
	case antigravity:
		// A continuous, two-tone lift curve, scaled with the UI.
		prevX, prevY := x-11, y+7
		for i := 1; i <= 32; i++ {
			t := float64(i) / 32
			nx, ny := x-11+22*t, y+7-15*math.Pow(math.Sin(math.Pi*t), 2.6)
			d.line(prevX, prevY, nx, ny, 4.2, mix(0x24bdd0, c, min(1, t*1.7)))
			prevX, prevY = nx, ny
		}
	}
}
func (d *dashboard) chevron(x, y, facing float64, c ink) {
	d.path(1.65, c, x-2*facing, y-4, x+2*facing, y, x-2*facing, y+4)
}
func (d *dashboard) clock(x, y float64, c ink) {
	d.arc(x, y, 5, 5, 0, 2*math.Pi, 1.15, c)
	d.path(1.1, c, x, y-2.6, x, y, x+2, y+1.2)
}
func (d *dashboard) refreshButton() {
	x := float64(panelWidth - 36)
	if d.fallback {
		b := box{x - 17, 14, 34, 34}
		if d.action(b, minimize) {
			d.round(b, 10, d.p.hover)
		}
		d.line(x-6, 31, x+6, 31, 1.7, d.p.body)
		x -= 39
	}
	if d.page == 0 {
		// The gear stays available during a refresh, including in the standalone panel.
		defer d.settingsButton(x)
		x -= 39
	}
	c := d.p.body
	b := box{x - 17, 14, 34, 34}
	if d.busy {
		c = d.p.accent
		for _, p := range []float64{x - 6, x, x + 6} {
			d.round(box{p - 1.6, 29.4, 3.2, 3.2}, 2, c)
		}
		return
	}
	if d.action(b, menuRefresh) {
		d.round(b, 10, d.p.hover)
		c = d.p.accent
	}
	d.arc(x, 31, 7.2, 7.2, .18, math.Pi*1.82, 1.65, c)
	d.path(1.65, c, x+1.35, 27.5, x+6.65, 27.5, x+6.65, 22.2)
}
func (d *dashboard) tile(b box, selected bool) {
	d.fill(box{b.x, b.y + 1.5, b.w, b.h}, 16, 0x081732, .045)
	border := d.p.line
	if selected {
		border = mix(border, d.p.accent, .65)
	}
	d.round(b, 16, border)
	d.round(b.inset(1), 15, d.p.card)
}
func (d *dashboard) bar(x, y, w, h float64, value float64, c ink) {
	d.round(box{x, y, w, h}, h/2, mix(d.p.card, c, .13))
	if value > 0 {
		d.round(box{x, y, max(2, w*value/100), h}, h/2, c)
	}
}

// Use the same warning threshold and stale data treatment on every page.
func (d *dashboard) quotaColors(id int, status string, remaining float64) (ink, ink) {
	switch {
	case status != "":
		return d.p.muted, d.p.muted
	case remaining <= 10:
		return d.p.alert, d.p.alert
	default:
		return d.p.providers[id], d.p.title
	}
}

// Don't juxtapose unrelated families if only one primary window is present.
func summaryGroup(ws []Window) (string, []Window) {
	if len(ws) == 0 {
		return "", nil
	}
	family := func(w Window) string {
		if name, _, ok := strings.Cut(w.Label, " · "); ok {
			return name
		}
		return ""
	}
	group := family(ws[0])
	var result []Window
	for _, w := range ws {
		if family(w) != group {
			continue
		}
		if group != "" {
			w.Label = strings.TrimPrefix(w.Label, group+" · ")
		}
		result = append(result, w)
		if len(result) == 2 {
			break
		}
	}
	return group, result
}
func (d *dashboard) home(readings [providerCount]Reading, now time.Time) {
	d.mark(brand, 15, 11, 40)
	status := d.tr("balances")
	if d.busy {
		status = d.tr("refreshing")
	} else if d.selected(menuRefresh) {
		status = d.tr("refresh")
	}
	if d.selected(panelSettings) {
		status = d.tr("settings")
	}
	if d.fallback {
		// Leave room for the standalone window's third header control.
		d.label(box{62, 8, 182, 24}, "agentBar", 18, 700, d.p.title, left)
		d.label(box{62, 32, 182, 20}, status, 12, 400, d.p.muted, left)
	} else {
		d.label(box{62, 11, 96, 39}, "agentBar", 21, 700, d.p.title, left)
		d.round(box{162, 23, 1, 17}, .5, mix(d.p.line, d.p.body, .14))
		d.label(box{175, 15, 108, 34}, status, 13, 400, d.p.muted, left)
	}
	d.refreshButton()
	compact := d.layout == compactList
	if compact {
		d.tile(box{12, cardTop, panelWidth - 24, compactRowHeight * providerCount}, false)
	}
	for id, r := range readings {
		b := box{12, float64(cardTop + id*cardStep), panelWidth - 24, cardHeight}
		if compact {
			b.y, b.h = float64(cardTop+id*compactRowHeight), compactRowHeight
		}
		selected := d.action(b, menuDetails+id)
		if compact {
			if id > 0 {
				d.round(box{30, b.y, 322, 1}, .5, d.p.line)
			}
			if selected {
				d.round(b.inset(4), 12, d.p.canvas)
			}
		} else {
			d.tile(b, selected)
		}
		y := b.y
		d.provider(id, 42, y+26)
		d.label(box{63, y + 10, 151, 31}, providerName(d.lang, id), 16, 600, d.p.title, left)
		arrow := d.p.muted
		if selected {
			arrow = d.p.accent
		}
		d.chevron(347, y+26, 1, arrow)

		windows := activeWindows(r, now)
		if len(windows) == 0 {
			d.empty(id, r.Status, y, selected)
			continue
		}
		tag, visible := summaryGroup(windows)
		switch {
		case r.Status != "":
			tag = d.tr(r.Status)
		case tag == "" && len(visible) < len(windows):
			tag = d.tr("models")
		case tag != "" && len(visible) < len(windows):
			tag += "  +"
		}
		d.label(box{216, y + 11, 112, 29}, tag, 12, 500, d.p.muted, right)
		if compact {
			d.compactRows(id, r.Status, visible, now, y)
			continue
		}
		w := float64(147)
		if len(visible) == 1 {
			w = 322
		}
		for i, l := range visible {
			x := float64(30 + i*175)
			label := safeLabel(d.tr(l.Label))
			c, valueColor := d.quotaColors(id, r.Status, l.Remaining)
			amount := percent(l.Remaining)
			valueSize := 28.
			if len(amount) > 3 {
				valueSize = 25
			}
			d.label(box{x - 1, y + 44, 74, 37}, amount, valueSize, 600, valueColor, left)
			d.label(box{x + 71, y + 48, w - 71, 30}, label, 13, 400, d.p.body, right)
			d.bar(x, y+86, w, 6, l.Remaining, c)
			text := countdown(d.lang, now, l.Reset)
			if text == "" {
				text = d.tr("noReset")
			}

			d.clock(x+5.5, y+110, d.p.muted)
			d.label(box{x + 17, y + 98, w - 16, 24}, text, 12.5, 400, d.p.muted, left)
		}
	}
	d.homeFooter(d.pageHeight() - (panelHeight - footerY))
}
func (d *dashboard) homeFooter(footerY float64) {
	globe := d.p.body
	b := box{13, footerY + 2, 200, 36}
	if d.action(b, chooseLanguage) {
		globe = d.p.accent
		d.round(b, 10, d.p.hover)
	}
	x, y := 32., footerY+20
	d.arc(x, y, 7.5, 7.5, 0, 2*math.Pi, 1.45, globe)
	d.arc(x, y, 3.25, 7.5, 0, 2*math.Pi, 1.2, globe)
	d.line(x-7.5, y, x+7.5, y, 1.2, globe)
	d.label(box{49, y - 15, 158, 30}, d.tr("native"), 13, 500, globe, left)
	quit := d.p.body
	b = box{260, footerY + 2, 109, 36}
	if d.action(b, menuExit) {
		quit = d.p.alert
		d.round(b, 10, mix(d.p.canvas, quit, .08))
	}
	d.label(box{264, y - 15, 65, 30}, d.tr("quit"), 13, 500, quit, right)
	d.arc(347, y, 6.7, 6.7, -.95, math.Pi+.95, 1.6, quit)
	d.line(347, y-8, 347, y-.5, 1.6, quit)
}
func (d *dashboard) empty(id int, status string, y float64, selected bool) {
	if status == "" {
		status = "pending"
	}
	accent := d.p.body
	if selected {
		accent = d.p.accent
	}
	if d.layout == compactList {
		y -= 11
	} else {
		d.round(box{29, y + 53, 324, 63}, 10, d.p.canvas)
	}
	msg := d.tr(status)
	hint := ""
	switch {
	case id == claude && status == "setup":
		msg = d.tr("install")
		accent = d.p.accent
		hint = d.tr("claudePlan")
	case id != claude && (status == "login" || status == "update" || status == "missing"):
		hint = cliCommand(id, status)
	}
	if hint == "" {
		d.label(box{41, y + 61, 300, 47}, msg, 14, 500, accent, center)
		return
	}
	d.label(box{38, y + 58, 306, 25}, msg, 14, 600, accent, center)
	d.label(box{38, y + 83, 306, 25}, hint, 12, 400, d.p.muted, center)
}

func (d *dashboard) heading(title string) {
	b := box{14, 14, 36, 34}
	if d.action(b, goBack) {
		d.round(b, 10, d.p.hover)
	}
	d.path(1.8, d.p.title, 33, 25, 27, 31, 33, 37)
	d.line(27, 31, 40, 31, 1.8, d.p.title)
	d.label(box{57, 11, 205, 39}, title, 19, 600, d.p.title, left)
}
func (d *dashboard) picker() {
	d.heading(d.tr("language"))
	d.tile(box{12, 62, 358, 430}, false)
	for i, lang := range languages {
		y := float64(72 + i*41)
		b := box{21, y, 340, 40}
		over := d.action(b, menuLanguage+i)
		c := d.p.title
		weight := 400
		if d.lang == lang {
			d.round(b, 10, d.p.selected)
			c = d.p.accent
			weight = 600
			d.path(1.9, c, 327, y+20, 331, y+24, 339, y+16)
		} else if over {
			d.round(b, 10, d.p.canvas)
		}
		d.label(box{38, y, 268, 40}, translate(lang, "native"), 15, weight, c, left)
	}
	d.footerBack()
}
func (d *dashboard) footerBack() {
	b := box{62, d.pageHeight() - 46, 258, 36}
	if d.action(b, footerAction) {
		d.round(b, 11, d.p.hover)
	}
	d.label(b, d.tr("resume"), 13, 500, d.p.body, center)
}
func cliCommand(id int, status string) string {
	exe := "codex"
	if id == antigravity {
		exe = "agy"
	}
	if status == "login" {
		return exe + " login"
	}
	return exe + " --version"
}

func (d *dashboard) waiting(id int, key string) {
	d.tile(box{12, 62, 358, 428}, false)
	if key == "" {
		key = "pending"
	}
	if id == claude {
		d.provider(id, 191, 107)
		d.label(box{24, 130, 334, 32}, d.tr(key), 17, 600, d.p.title, center)
		d.label(box{24, 162, 334, 30}, d.tr("claudePlan"), 13, 400, d.p.body, center)
		steps := []string{"claudeConnect", "claudeSession", "claudeRead"}
		if d.connected {
			steps = steps[1:]
		}
		for i, step := range steps {
			y := 213. + float64(i)*83
			d.round(box{32, y, 24, 24}, 12, d.p.selected)
			d.label(box{32, y, 24, 24}, fmt.Sprint(i+1), 13, 600, d.p.accent, center)
			d.label(box{68, y + 1, 279, 77}, d.tr(step), 14, 400, d.p.body, left)
		}
		return
	}
	d.provider(id, 191, 171)
	d.label(box{25, 192, 332, 51}, d.tr(key), 14, 600, d.p.title, center)
	d.label(box{23, 246, 336, 39}, d.tr("cli"), 13, 400, d.p.body, center)
	d.round(box{65, 292, 252, 43}, 10, d.p.canvas)
	d.label(box{69, 292, 244, 43}, cliCommand(id, key), 16, 600, d.p.title, center)
}

func (d *dashboard) detail(id int, r Reading, now time.Time) {
	d.heading(providerName(d.lang, id))
	d.refreshButton()
	windows := activeWindows(r, now)
	n := len(windows)
	if d.offset >= n {
		d.offset = max(0, (n-1)/detailCount*detailCount)
	}
	if n == 0 {
		d.waiting(id, r.Status)
	} else {
		state := d.tr("balances")
		if r.Status != "" {
			state = d.tr(r.Status)
		}
		d.label(box{24, 57, 138, 25}, state, 13, 500, d.p.body, left)
		if !r.Updated.IsZero() {
			d.label(box{160, 57, 198, 25}, d.tr("updated")+" "+r.Updated.Local().Format("01/02 15:04"), 12, 400, d.p.muted, right)
		}
		rows := windows[d.offset:min(n, d.offset+detailCount)]
		for i, item := range rows {
			y := float64(94 + i*100)
			h := 91.
			if n <= 2 {
				y = float64(96 + i*198)
				h = 185
			}
			d.tile(box{12, y, 358, h}, false)
			label := safeLabel(d.tr(item.Label))
			if id == antigravity && !strings.Contains(label, " · ") {
				label = "Gemini · " + label
			}
			base := y + 23
			if n <= 2 {
				base = y + 36
			}
			d.label(box{30, base - 16, 228, 32}, label, 15, 600, d.p.title, left)
			valueSize := 18.
			if n <= 2 {
				valueSize = 24
			}
			c, valueColor := d.quotaColors(id, r.Status, item.Remaining)
			d.label(box{259, base - 17, 93, 34}, percent(item.Remaining), valueSize, 600, valueColor, right)
			barY := base + 19
			if n <= 2 {
				barY += 9
			}
			d.bar(30, barY, 322, 6, item.Remaining, c)
			if item.Reset.IsZero() {
				d.label(box{30, barY + 10, 322, 29}, d.tr("noReset"), 13, 400, d.p.muted, left)
			} else {
				if n <= 2 {
					d.label(box{30, barY + 20, 322, 34}, countdown(d.lang, now, item.Reset), 17, 600, d.p.body, left)
					barY += 45
				}
				d.clock(36, barY+24, d.p.muted)
				d.label(box{49, barY + 9, 303, 30}, d.tr("reset")+"  "+item.Reset.Local().Format("2006-01-02  15:04"), 13, 400, d.p.muted, left)
			}
		}
	}
	switch {
	case id == claude:
		key := "install"
		if d.connected {
			key = "uninstall"
		}
		b := box{18, 497, 346, 39}
		c := d.p.body
		if !d.connected {
			c = d.p.accent
			d.round(b, 10, d.p.selected)
		}
		if d.action(b, menuHook) {
			if d.connected {
				c = d.p.alert
			}
			d.round(b, 10, mix(d.p.canvas, c, .1))
		}
		d.label(b, d.tr(key), 14, 600, c, center)
	case n > detailCount:
		d.label(box{95, 498, 192, 39}, fmt.Sprintf("%d   /   %d", d.offset/detailCount+1, (n+detailCount-1)/detailCount), 14, 500, d.p.body, center)
		if d.offset > 0 {
			b := box{13, 498, 76, 39}
			if d.action(b, pagePrev) {
				d.round(b, 10, d.p.hover)
			}
			d.chevron(50, 517, -1, d.p.body)
		}
		if n > d.offset+detailCount {
			b := box{293, 498, 76, 39}
			if d.action(b, pageNext) {
				d.round(b, 10, d.p.hover)
			}
			d.chevron(332, 517, 1, d.p.body)
		}
	case n == 0 && !d.busy:
		b := box{62, 500, 258, 36}
		if d.action(b, retryAction) {
			d.round(b, 11, d.p.hover)
		}
		d.label(b, d.tr("retry"), 13, 600, d.p.accent, center)
	default:
		d.footerBack()
	}
}
