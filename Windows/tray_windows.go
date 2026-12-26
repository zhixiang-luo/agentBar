// agentBar uses a hidden top-level window so Explorer can broadcast TaskbarCreated.
package main

import (
	"context"
	"os"
	"runtime"
	"strings"
	"sync"
	"syscall"
	"time"
	"unsafe"
)

var (
	user32      = syscall.NewLazyDLL("user32.dll")
	kernel32    = syscall.NewLazyDLL("kernel32.dll")
	notifyIcon  = syscall.NewLazyDLL("shell32.dll").NewProc("Shell_NotifyIconW")
	defaultProc = user32.NewProc("DefWindowProcW")
	post        = user32.NewProc("PostMessageW")
	destroyMenu = user32.NewProc("DestroyMenu")
	appendMenu  = user32.NewProc("AppendMenuW")
	active      *trayApp // UI thread only
)

const (
	wmTray    = 0x8001
	wmReading = 0x8002
	wmTimer   = 0x113
	wmDestroy = 2
	wmClose   = 0x10
	separator = 0x800
	disabled  = 0x3
	checked   = 0x8
	popup     = 0x10
)

type point struct{ X, Y int32 }
type message struct {
	window         uintptr
	id             uint32
	wParam, lParam uintptr
	tick           uint32
	cursor         point
	reserved       uint32
}
type windowClass struct {
	size, style                        uint32
	proc                               uintptr
	classExtra, windowExtra            int32
	instance, icon, cursor, background uintptr
	menu, name                         *uint16
	smallIcon                          uintptr
}
type iconData struct {
	size                uint32
	window              uintptr
	id, flags, callback uint32
	icon                uintptr
	tip                 [128]uint16
	state, mask         uint32
	info                [256]uint16
	timeout             uint32
	title               [64]uint16
	infoFlags           uint32
	guid                [16]byte
	balloon             uintptr
}
type trayApp struct {
	panelClass        uintptr
	panel             *nativePanel
	lastDismiss       time.Time
	ctx               context.Context
	icon              iconData
	taskbar           uintptr
	language          string
	layout            panelLayout
	readings          [providerCount]Reading
	fetching          [providerCount]bool
	results           chan result
	visible, menuOpen bool
	workers           sync.WaitGroup
	fallback          uintptr
	fallbackShown     bool
	testAttempts      int
	testExit          int
}
type result struct {
	id    int
	value Reading
}

func wide(s string) *uint16 {
	w, _ := syscall.UTF16PtrFromString(s)
	return w
}

func (a *trayApp) notify(operation uintptr) bool {
	ok, _, _ := notifyIcon.Call(operation, uintptr(unsafe.Pointer(&a.icon)))
	return ok != 0
}

func (a *trayApp) updateTip() {
	defer a.drawPanel(nil)
	lines := []string{"agentBar"}
	for id, r := range a.readings {
		if r.Status != "" {
			continue
		}
		for _, w := range r.Windows {
			if w.Reset.IsZero() || w.Reset.After(time.Now()) {
				lines = append(lines, providerName(a.language, id)+" · "+safeLabel(translate(a.language, w.Label))+" "+translate(a.language, "remaining")+" "+percent(w.Remaining))
				break
			}
		}
	}
	tip, _ := syscall.UTF16FromString(strings.Join(lines, "\n"))
	prior := a.icon.tip
	clear(a.icon.tip[:])
	copy(a.icon.tip[:127], tip)
	if a.visible && prior == a.icon.tip {
		return
	}
	if a.visible && !a.notify(1) {
		a.visible = false
	}
	if !a.visible {
		a.visible = a.notify(0) || a.notify(1)
	}
	if !a.visible {
		lines[0] = translate(a.language, "menu") + "  ▾"
		if a.panel != nil && !a.panel.fallback {
			a.dismiss()
		}
		if a.openPanel(true) {
			a.fallbackShown = true
		} else {
			a.showFallback(strings.Join(lines, "\r\n"))
		}
	} else if a.fallbackShown {
		a.dismiss()
		user32.NewProc("ShowWindow").Call(a.icon.window, 0)
		a.fallbackShown = false
	}
}

// Keep the menu reachable on remote or restricted desktops where Explorer
// rejects both the app and system tray icons. Hide the window on recovery.
func (a *trayApp) showFallback(text string) {
	if a.fallback == 0 {
		var rect [4]int32
		user32.NewProc("GetClientRect").Call(a.icon.window, uintptr(unsafe.Pointer(&rect)))
		a.fallback, _, _ = user32.NewProc("CreateWindowExW").Call(0, uintptr(unsafe.Pointer(wide("BUTTON"))), 0,
			0x50012000, 0, 0, uintptr(rect[2]), uintptr(rect[3]), a.icon.window, 500, 0, 0)
		if a.fallback == 0 {
			return
		}
		font, _, _ := syscall.NewLazyDLL("gdi32.dll").NewProc("GetStockObject").Call(17)
		user32.NewProc("SendMessageW").Call(a.fallback, 0x30, font, 1)
	}
	user32.NewProc("SetWindowTextW").Call(a.fallback, uintptr(unsafe.Pointer(wide(text))))
	if !a.fallbackShown {
		user32.NewProc("ShowWindow").Call(a.icon.window, 4)
		a.fallbackShown = true
	}
}

func (a *trayApp) fallbackReady() bool {
	if a.panel != nil && a.panel.fallback {
		shown, _, _ := user32.NewProc("IsWindowVisible").Call(a.panel.hwnd)
		return shown != 0 && len(a.panel.targets) > 0
	}
	shown, _, _ := user32.NewProc("IsWindowVisible").Call(a.fallback)
	length, _, _ := user32.NewProc("GetWindowTextLengthW").Call(a.fallback)
	return shown != 0 && length != 0
}

func (a *trayApp) refresh(manual bool) {
	a.readings[claude] = fetchClaude()
	for _, id := range []int{codex, antigravity} {
		if a.fetching[id] || !retryAllowed(a.readings[id], manual) {
			continue
		}
		a.fetching[id] = true
		if len(a.readings[id].Windows) == 0 {
			a.readings[id] = Reading{Status: "refreshing"}
		}
		a.workers.Add(1)
		go func(id int, hwnd uintptr) {
			defer a.workers.Done()
			var r Reading
			if id == codex {
				r = fetchCodex(a.ctx)
			} else {
				r = fetchAntigravity(a.ctx)
			}
			select {
			case a.results <- result{id, r}:
				post.Call(hwnd, wmReading, 0, 0)
			case <-a.ctx.Done():
			}
		}(id, a.icon.window)
	}
	a.updateTip()
}

func add(menu, flags, id uintptr, label string) bool {
	s := strings.ReplaceAll(label, "&", "&&")
	ok, _, _ := appendMenu.Call(menu, flags, id, uintptr(unsafe.Pointer(wide(s))))
	return ok != 0
}

func (a *trayApp) buildMenu(installed bool) uintptr {
	menu, _, _ := user32.NewProc("CreatePopupMenu").Call()
	if menu == 0 {
		return 0
	}
	good := true
	tr := func(key string) string { return translate(a.language, key) }
	row := func(flags, id uintptr, label string) {
		if !add(menu, flags, id, label) {
			good = false
		}
	}
	now := time.Now()
	for id, reading := range a.readings {
		for _, line := range panelRows(a.language, id, reading, now) {
			row(0, uintptr(menuDetails+id), line)
		}
		row(separator, 0, "")
	}
	if a.fetching[codex] || a.fetching[antigravity] {
		row(disabled, 0, tr("refreshing"))
	} else {
		row(0, menuRefresh, tr("refresh"))
	}
	if installed {
		row(0, menuHook, tr("uninstall"))
	} else {
		row(0, menuHook, tr("install"))
	}
	choices, _, _ := user32.NewProc("CreatePopupMenu").Call()
	for i, lang := range languages {
		var flags uintptr
		if lang == a.language {
			flags = checked
		}
		if !add(choices, flags, uintptr(menuLanguage+i), translate(lang, "native")) {
			good = false
		}
	}
	if choices == 0 || !add(menu, popup, choices, tr("language")+"  ·  "+tr("native")) {
		destroyMenu.Call(choices)
		good = false
	}
	layouts, _, _ := user32.NewProc("CreatePopupMenu").Call()
	for _, id := range []int{menuDual, menuCompact} {
		var flags uintptr
		if (id == menuCompact) == (a.layout == compactList) {
			flags = checked
		}
		if !add(layouts, flags, uintptr(id), tr(string(layoutForAction(id)))) {
			good = false
		}
	}
	if layouts == 0 || !add(menu, popup, layouts, tr("panelLayout")) {
		destroyMenu.Call(layouts)
		good = false
	}
	row(separator, 0, "")
	row(0, menuExit, tr("quit"))
	if !good {
		destroyMenu.Call(menu)
		return 0
	}
	return menu
}

func (a *trayApp) dialog(body string, flags uintptr) uintptr {
	owner := a.icon.window
	if a.panel != nil {
		owner = a.panel.hwnd
	}
	answer, _, _ := user32.NewProc("MessageBoxW").Call(owner, uintptr(unsafe.Pointer(wide(body))), uintptr(unsafe.Pointer(wide("agentBar"))), flags)
	return answer
}

func (a *trayApp) showNative() {
	if a.menuOpen {
		return
	}
	a.menuOpen = true
	defer func() { a.menuOpen = false }()
	a.readings[claude] = fetchClaude()
	installed := claudeHookInstalled()
	menu := a.buildMenu(installed)
	if menu == 0 {
		return
	}
	defer destroyMenu.Call(menu)
	var p point
	user32.NewProc("GetCursorPos").Call(uintptr(unsafe.Pointer(&p)))
	user32.NewProc("SetForegroundWindow").Call(a.icon.window)
	// Return the command ID, accept either mouse button, align to the cursor.
	id, _, _ := user32.NewProc("TrackPopupMenu").Call(menu, 0x100|0x02|0x08|0x20, uintptr(p.X), uintptr(p.Y), 0, a.icon.window, 0)
	post.Call(a.icon.window, 0, 0, 0)
	if v := a.panel; v != nil && !v.fallback {
		// Resize the original tray panel in place. The pointer may now be
		// over the submenu, far from the edge that anchored the panel.
		if id == menuDual || id == menuCompact {
			setForeground.Call(v.hwnd)
			user32.NewProc("SetFocus").Call(v.hwnd)
		} else {
			a.dismiss()
		}
	}
	a.command(id, installed)
}

func (a *trayApp) command(id uintptr, installed bool) {
	tr := func(key string) string { return translate(a.language, key) }
	switch {
	case id == menuRefresh:
		a.refresh(true)
	case id == menuExit:
		post.Call(a.icon.window, wmClose, 0, 0)
	case id == menuDual || id == menuCompact:
		layout := layoutForAction(int(id))
		if layout != a.layout {
			if err := saveLayout(layout); err != nil {
				a.dialog(tr("layoutError"), 0x30)
				return
			}
			a.layout = layout
		}
		if a.panel != nil {
			a.panel.navigate(0)
			a.drawPanel(nil)
		} else if a.visible {
			a.openPanel(false)
		}
	case id == menuHook:
		key := "installConfirm"
		if installed {
			key = "uninstallConfirm"
		}
		if a.dialog(tr(key), 0x24|0x100) != 6 {
			return
		}
		if err := setClaudeHook(!installed); err != nil {
			a.dialog(tr("hookError"), 0x30)
			return
		}
		if !installed {
			a.dialog(tr("saved"), 0x40)
		}
		a.readings[claude] = fetchClaude()
		a.updateTip()
	case id >= menuLanguage && id < menuLanguage+uintptr(len(languages)):
		lang := languages[id-menuLanguage]
		if err := saveLanguage(lang); err != nil {
			a.dialog(tr("saveError"), 0x30)
			return
		}
		a.language = lang
		a.updateTip()
	case id >= menuDetails && id < menuDetails+providerCount:
		n := int(id - menuDetails)
		a.dialog(strings.Join(panelRows(a.language, n, a.readings[n], time.Now()), "\n\n"), 0x40)
	}
}

func (a *trayApp) consumeResults() {
	for {
		select {
		case update := <-a.results:
			a.fetching[update.id] = false
			a.readings[update.id] = update.value
		default:
			return
		}
	}
}

func windowProc(hwnd, msg, wParam, lParam uintptr) uintptr {
	a := active
	switch msg {
	case 0x111: // WM_COMMAND, BN_CLICKED
		if wParam == 500 && lParam == a.fallback {
			a.showNative()
		}
	case wmTray:
		switch lParam & 0xffff {
		case 0x202, 0x205, 0x7b, 0x400, 0x401:
			a.toggle()
		}
	case wmTimer:
		if wParam == 3 {
			a.testAttempts++
			a.updateTip()
			if a.visible || a.testAttempts >= 15 {
				user32.NewProc("KillTimer").Call(hwnd, 3)
				if !a.visible {
					a.testExit = 14
					if a.fallbackReady() {
						a.testExit = 17
					}
				}
				post.Call(hwnd, wmClose, 0, 0)
			}
		} else if wParam == 1 {
			a.refresh(false)
		} else {
			if a.panel != nil && !a.menuOpen {
				a.readings[claude] = fetchClaude()
			}
			a.consumeResults()
			a.updateTip()
		}
	case wmReading:
		a.consumeResults()
		a.updateTip()
	case wmClose:
		user32.NewProc("DestroyWindow").Call(hwnd)
	case wmDestroy:
		a.dismiss()
		if a.visible {
			a.notify(2)
		}
		user32.NewProc("PostQuitMessage").Call(0)
	default:
		if a.taskbar != 0 && msg == a.taskbar {
			a.visible = false
			a.updateTip()
		} else {
			value, _, _ := defaultProc.Call(hwnd, msg, wParam, lParam)
			return value
		}
	}
	return 0
}

func runTray(test bool) int {
	runtime.LockOSThread()
	defer runtime.UnlockOSThread()
	ctx, cancel := context.WithCancel(context.Background())
	a := &trayApp{ctx: ctx, language: languages[0], layout: dualColumn, results: make(chan result, providerCount)}
	defer func() { cancel(); a.workers.Wait() }()
	active = a
	if !test {
		a.language = loadLanguage()
		a.layout = loadLayout()
		mutex, _, err := kernel32.NewProc("CreateMutexW").Call(0, 0, uintptr(unsafe.Pointer(wide("Local\\agentBar.Tray"))))
		if mutex == 0 {
			return 1
		}
		defer kernel32.NewProc("CloseHandle").Call(mutex)
		if err == syscall.ERROR_ALREADY_EXISTS {
			return 0
		}
	}
	if p := user32.NewProc("SetProcessDpiAwarenessContext"); p.Find() == nil {
		p.Call(^uintptr(3))
	} else {
		user32.NewProc("SetProcessDPIAware").Call()
	}
	a.taskbar, _, _ = user32.NewProc("RegisterWindowMessageW").Call(uintptr(unsafe.Pointer(wide("TaskbarCreated"))))
	instance, _, _ := kernel32.NewProc("GetModuleHandleW").Call(0)
	size, _, _ := user32.NewProc("GetSystemMetrics").Call(49)
	icon, _, _ := user32.NewProc("CreateIconFromResourceEx").Call(uintptr(unsafe.Pointer(&iconPNG[0])), uintptr(len(iconPNG)), 1, 0x30000, size, size, 0)
	if icon == 0 {
		return 10
	}
	defer user32.NewProc("DestroyIcon").Call(icon)
	a.panelClass = registerPanel(instance, icon)
	name := wide("agentBar.Tray.Window")
	wc := windowClass{instance: instance, proc: syscall.NewCallback(windowProc), name: name, icon: icon, smallIcon: icon}
	wc.size = uint32(unsafe.Sizeof(wc))
	atom, _, _ := user32.NewProc("RegisterClassExW").Call(uintptr(unsafe.Pointer(&wc)))
	if atom == 0 {
		return 11
	}
	// Caption + close/minimize controls. Initially hidden on normal desktops.
	dpi := uintptr(96)
	if proc := user32.NewProc("GetDpiForSystem"); proc.Find() == nil {
		dpi, _, _ = proc.Call()
	}
	if dpi < 96 {
		dpi = 96
	}
	hwnd, _, _ := user32.NewProc("CreateWindowExW").Call(0, atom, uintptr(unsafe.Pointer(wide("agentBar"))), 0x00CA0000, 0x80000000, 0, 410*dpi/96, 174*dpi/96, 0, 0, instance, 0)
	if hwnd == 0 {
		return 12
	}
	a.icon = iconData{size: uint32(unsafe.Sizeof(iconData{})), window: hwnd, id: 1, flags: 7, callback: wmTray, icon: icon}

	if test {
		// Exercise the same native menu and window paths without reading any user data.
		a.readings[codex] = Reading{Windows: []Window{{"5h", 71, time.Now().Add(time.Hour)}}}
		a.readings[claude] = Reading{Status: "setup"}
		a.readings[antigravity] = Reading{Status: "login"}
		if !a.openPanel(true) {
			return 18
		}
		for _, lang := range languages {
			a.language = lang
			a.layout = dualColumn
			for _, page := range []int{0, panelSettings, chooseLanguage, menuDetails, menuDetails + 1, menuDetails + 2} {
				a.panel.navigate(page)
				if !a.drawPanel(nil) || len(a.panel.targets) == 0 {
					return 18
				}
			}
			a.layout = compactList
			a.panel.navigate(0)
			if !a.drawPanel(nil) || a.panel.shownHeight != a.panel.px(compactHeight+margin) {
				return 18
			}
			menu := a.buildMenu(false)
			if menu == 0 {
				return 13
			}
			destroyMenu.Call(menu)
		}
		// Also exercise the fallback even on a desktop with a working tray.
		a.fallbackShown = true
		if !a.fallbackReady() {
			return 14
		}
		// Pump messages while waiting for Explorer, including TaskbarCreated.
		if timer, _, _ := user32.NewProc("SetTimer").Call(hwnd, 3, 400, 0); timer == 0 {
			return 15
		}

	} else {
		a.refresh(false)
		user32.NewProc("SetTimer").Call(hwnd, 1, 180000, 0)
		user32.NewProc("SetTimer").Call(hwnd, 2, 10000, 0)
	}
	get := user32.NewProc("GetMessageW")
	dispatch := user32.NewProc("DispatchMessageW")
	translateMessage := user32.NewProc("TranslateMessage")
	var msg message
	for {
		ok, _, _ := get.Call(uintptr(unsafe.Pointer(&msg)), 0, 0, 0)
		if int32(ok) == -1 {
			return 15
		}
		if ok == 0 {
			break
		}
		translateMessage.Call(uintptr(unsafe.Pointer(&msg)))
		dispatch.Call(uintptr(unsafe.Pointer(&msg)))
	}
	return a.testExit
}

func main() {
	if len(os.Args) == 2 {
		switch os.Args[1] {
		case "--claude-statusline":
			if err := claudeStatusLine(os.Stdin); err != nil {
				if err == errClaudeData {
					os.Exit(21)
				}
				os.Exit(22)
			}
			return
		case "--self-test":
			os.Exit(runTray(true))
		}
		os.Exit(2)
	}
	if len(os.Args) != 1 {
		os.Exit(2)
	}
	os.Exit(runTray(false))
}
