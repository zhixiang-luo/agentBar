package main

import (
	"math"
	"syscall"
	"time"
	"unsafe"
)

var (
	showWindow    = user32.NewProc("ShowWindow")
	setForeground = user32.NewProc("SetForegroundWindow")
	loadCursor    = user32.NewProc("LoadCursorW")
	setCursor     = user32.NewProc("SetCursor")
	trackMouse    = user32.NewProc("TrackMouseEvent")
	getKeyState   = user32.NewProc("GetKeyState")
)

type nativePanel struct {
	dashboard
	hwnd         uintptr
	buffer       buffer
	pressed      int
	tracking     bool
	anchorBottom bool
	shownHeight  int
}

type monitorInfo struct {
	size          uint32
	monitor, work rect
	flags         uint32
}

func placement(fallback bool, height float64) (float64, point, bool) {
	var cursor point
	user32.NewProc("GetCursorPos").Call(uintptr(unsafe.Pointer(&cursor)))
	m, _, _ := user32.NewProc("MonitorFromPoint").Call(uintptr(uint32(cursor.X))|uintptr(uint32(cursor.Y))<<32, 2)
	info := monitorInfo{size: uint32(unsafe.Sizeof(monitorInfo{}))}
	user32.NewProc("GetMonitorInfoW").Call(m, uintptr(unsafe.Pointer(&info)))
	b := info.work
	if b.right <= b.left || b.bottom <= b.top {
		b = rect{0, 0, 1024, 720}
	}
	var dpi, dpiY uint32
	proc := syscall.NewLazyDLL("shcore.dll").NewProc("GetDpiForMonitor")
	if proc.Find() == nil {
		proc.Call(m, 0, uintptr(unsafe.Pointer(&dpi)), uintptr(unsafe.Pointer(&dpiY)))
	}
	scale := min(4, max(1, float64(dpi)/96))
	scale = min(scale, float64(b.right-b.left-12)/panelWidth, float64(b.bottom-b.top-12)/panelHeight)
	scale = max(.5, scale)
	px := func(f float64) int32 { return int32(math.Round(f * scale)) }
	anchorBottom := fallback || cursor.Y >= b.top+px(panelHeight/2)
	x, y := cursor.X-px(panelWidth/2), cursor.Y-px(height+12)
	if !anchorBottom {
		y = cursor.Y + px(12)
	}
	if fallback {
		x, y = b.right-px(panelWidth+16), b.bottom-px(height+16)
	}
	x = max(b.left+6, min(x, b.right-px(panelWidth)-6))
	y = max(b.top+6, min(y, b.bottom-px(height)-6))
	return scale, point{x - px(margin), y - px(margin)}, anchorBottom
}

// Preserve the edge next to the tray as settings or details open. Read the
// actual bounds in case the user dragged the standalone window to another edge.
func (v *nativePanel) resizedPosition(height int) *point {
	var r rect
	if ok, _, _ := user32.NewProc("GetWindowRect").Call(v.hwnd, uintptr(unsafe.Pointer(&r))); ok == 0 {
		return nil
	}
	y := r.top
	if v.anchorBottom {
		y = r.bottom - int32(height)
	}
	m, _, _ := user32.NewProc("MonitorFromWindow").Call(v.hwnd, 2)
	info := monitorInfo{size: uint32(unsafe.Sizeof(monitorInfo{}))}
	if ok, _, _ := user32.NewProc("GetMonitorInfoW").Call(m, uintptr(unsafe.Pointer(&info))); ok != 0 {
		edge := int32(v.px(0)) - 6
		y = max(info.work.top-edge, min(y, info.work.bottom+edge-int32(height)))
	}
	return &point{r.left, y}
}

func registerPanel(instance, icon uintptr) uintptr {
	wc := windowClass{instance: instance, proc: syscall.NewCallback(panelProc), name: wide("agentBar.QuotaPanel"), icon: icon, smallIcon: icon}
	wc.size = uint32(unsafe.Sizeof(wc))
	atom, _, _ := user32.NewProc("RegisterClassExW").Call(uintptr(unsafe.Pointer(&wc)))
	return atom
}

func (a *trayApp) openPanel(fallback bool) bool {
	if a.panel != nil {
		return true
	}
	if a.panelClass == 0 {
		return false
	}
	view := &nativePanel{}
	view.fallback = fallback
	view.dark = useDarkTheme()
	view.layout = a.layout
	scale, pos, anchorBottom := placement(fallback, view.pageHeight())
	view.anchorBottom = anchorBottom
	if !view.buffer.create(scale) {
		return false
	}
	view.surface = &view.buffer.surface
	style := uintptr(0x80000 | 0x80 | 8) // layered, tool window, above the taskbar
	if fallback {
		style = 0x80000 | 0x40000
	} // reachable from Alt+Tab and the taskbar
	instance, _, _ := kernel32.NewProc("GetModuleHandleW").Call(0)
	hwnd, _, _ := user32.NewProc("CreateWindowExW").Call(style, a.panelClass, uintptr(unsafe.Pointer(wide("agentBar"))), 0x80000000,
		uintptr(pos.X), uintptr(pos.Y), uintptr(view.width), uintptr(view.px(view.pageHeight()+margin)), 0, 0, instance, 0)
	if hwnd == 0 {
		view.buffer.close()
		return false
	}
	view.hwnd = hwnd
	a.panel = view
	if !a.drawPanel(&pos) {
		a.dismiss()
		return false
	}
	if fallback {
		showWindow.Call(hwnd, 4)
	} else {
		showWindow.Call(hwnd, 5)
		setForeground.Call(hwnd)
		user32.NewProc("SetFocus").Call(hwnd)
	}
	return true
}
func (a *trayApp) drawPanel(pos *point) bool {
	v := a.panel
	if v == nil {
		return true
	}
	v.lang = a.language
	v.layout = a.layout
	v.busy = a.fetching[codex] || a.fetching[antigravity]
	v.connected = a.readings[claude].Status != "setup"
	v.frame(a.readings, time.Now())
	height := v.px(v.pageHeight() + margin)
	if pos == nil && v.shownHeight != height {
		pos = v.resizedPosition(height)
	}
	if !v.text(v.lang) || !v.buffer.display(v.hwnd, pos, height) {
		return false
	}
	v.shownHeight = height
	return true
}
func (a *trayApp) dismiss() {
	if v := a.panel; v != nil {
		a.panel = nil
		user32.NewProc("DestroyWindow").Call(v.hwnd)
		v.buffer.close()
	}
}
func (a *trayApp) toggle() {
	if a.menuOpen {
		return
	}
	if a.panel != nil {
		if !a.panel.fallback {
			a.dismiss()
		}
		return
	}
	if time.Since(a.lastDismiss) < 200*time.Millisecond {
		return
	}
	a.readings[claude] = fetchClaude()
	if !a.openPanel(false) {
		a.showNative()
	}
}
func (a *trayApp) back() {
	v := a.panel
	if v.page != 0 {
		v.navigate(0)
		a.drawPanel(nil)
	} else if v.fallback {
		showWindow.Call(v.hwnd, 6)
	} else {
		a.dismiss()
	}
}
func (a *trayApp) selectAction(id int) {
	v := a.panel
	if v == nil || a.menuOpen || id == 0 {
		return
	}
	switch {
	case id == minimize:
		showWindow.Call(v.hwnd, 6)
		return
	case id == goBack || id == footerAction:
		a.back()
		return
	case id == pageNext:
		v.offset += detailCount
		v.focus, v.hover = 0, 0
	case id == pagePrev:
		v.offset = max(0, v.offset-detailCount)
		v.focus, v.hover = 0, 0
	case id == panelSettings || id == chooseLanguage || id >= menuDetails && id < menuDetails+providerCount:
		v.navigate(id)
	default:
		a.menuOpen = true
		if id == retryAction {
			id = menuRefresh
		}
		a.command(uintptr(id), v.connected)
		a.menuOpen = false
		if id == menuDual || id == menuCompact {
			return // command also redraws after a layout change via the native menu.
		}
		if id >= menuLanguage && id < menuLanguage+len(languages) {
			v.navigate(0)
		}
	}
	a.drawPanel(nil)
}

func (a *trayApp) key(key uintptr) {
	v := a.panel
	switch key {
	case 0x1b, 8, 0x25:
		a.back()
		return
	case 0x09, 0x28, 0x26:
		step := 1
		shift, _, _ := getKeyState.Call(0x10)
		if key == 0x26 || key == 9 && shift&0x8000 != 0 {
			step = -1
		}
		v.move(step)
	case 0xd, 0x20, 0x27:
		if v.focus != 0 {
			a.selectAction(v.focus)
		}
		return
	case 0x21, 0x22:
		for _, t := range v.targets {
			if key == 0x21 && t.id == pagePrev || key == 0x22 && t.id == pageNext {
				a.selectAction(t.id)
				return
			}
		}
	case 0x74:
		if !v.busy {
			a.selectAction(menuRefresh)
		}
		return
	case 0x79, 0x5d: // F10 or Menu: standard Windows controls for assistive technology
		a.showNative()
		return
	default:
		return
	}
	a.drawPanel(nil)
}
func (v *nativePanel) cursor() {
	id := uintptr(32512)
	if v.hover != 0 {
		id = 32649
	}
	c, _, _ := loadCursor.Call(0, id)
	setCursor.Call(c)
}
func panelProc(hwnd, msg, w, l uintptr) uintptr {
	a := active
	v := a.panel
	if v != nil && v.hwnd == hwnd {
		switch msg {
		case 6: // WM_ACTIVATE
			if w&0xffff == 0 && !v.fallback && !a.menuOpen {
				a.lastDismiss = time.Now()
				a.dismiss()
			}
			return 0
		case wmClose:
			if v.fallback {
				post.Call(a.icon.window, wmClose, 0, 0)
			} else {
				a.dismiss()
			}
			return 0
		case 0x1a, 0x31a:
			v.dark = useDarkTheme()
			a.drawPanel(nil)
			return 0
		case 0x20:
			v.cursor()
			return 1
		case 0x104:
			if w == 0x79 {
				a.key(w)
				return 0
			}
		case 0x100:
			a.key(w)
			return 0
		case 0x200, 0x201, 0x202:
			x, y := float64(int16(l))/v.scale-margin, float64(int16(l>>16))/v.scale-margin
			id := v.hit(x, y)
			switch msg {
			case 0x200:
				if !v.tracking {
					event := struct {
						size, flags uint32
						hwnd        uintptr
						timeout     uint32
					}{flags: 2, hwnd: hwnd}
					event.size = uint32(unsafe.Sizeof(event))
					trackMouse.Call(uintptr(unsafe.Pointer(&event)))
					v.tracking = true
				}
				if v.hover != id {
					v.hover, v.focus = id, 0
					v.cursor()
					a.drawPanel(nil)
				}
			case 0x201:
				if x < 0 || y < 0 || x >= panelWidth || y >= v.pageHeight() {
					if !v.fallback {
						a.dismiss()
					}
				} else if v.fallback && y < cardTop && id == 0 {
					user32.NewProc("SendMessageW").Call(hwnd, 0xa1, 2, 0)
				} else {
					v.pressed = id
					user32.NewProc("SetCapture").Call(hwnd)
				}
			case 0x202:
				pressed := v.pressed
				v.pressed = 0
				user32.NewProc("ReleaseCapture").Call()
				if pressed == id {
					a.selectAction(id)
				}
			}
			return 0
		case 0x2a3:
			v.tracking = false
			if v.hover != 0 {
				v.hover = 0
				a.drawPanel(nil)
			}
			return 0
		case 0x317, 0x318: // WM_PRINT / WM_PRINTCLIENT
			gdi.NewProc("BitBlt").Call(w, 0, 0, uintptr(v.width), uintptr(v.shownHeight), v.buffer.dc, 0, 0, 0xcc0020)
			return 0
		}
	}
	result, _, _ := defaultProc.Call(hwnd, msg, w, l)
	return result
}
