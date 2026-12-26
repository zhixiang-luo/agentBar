package main

import (
	"math"
	"strings"
	"syscall"
	"unicode"
	"unsafe"
)

var (
	gdi          = syscall.NewLazyDLL("gdi32.dll")
	createDC     = gdi.NewProc("CreateCompatibleDC")
	createDIB    = gdi.NewProc("CreateDIBSection")
	deleteDC     = gdi.NewProc("DeleteDC")
	selectObject = gdi.NewProc("SelectObject")
	deleteObject = gdi.NewProc("DeleteObject")
	createFont   = gdi.NewProc("CreateFontW")
	setInk       = gdi.NewProc("SetTextColor")
	drawText     = user32.NewProc("DrawTextW")
	setLayer     = user32.NewProc("UpdateLayeredWindow")
	measureText  = gdi.NewProc("GetTextExtentPoint32W")
	flush        = gdi.NewProc("GdiFlush")
)

type rect struct{ left, top, right, bottom int32 }

type dibHeader struct {
	size                                                              uint32
	width, height                                                     int32
	planes, depth                                                     uint16
	compression, imageSize, xResolution, yResolution, used, important uint32
}

type textStyle struct {
	family         string
	weight, height int
}

func familyFor(s, lang string) string {
	switch {
	case strings.IndexFunc(s, func(r rune) bool { return unicode.In(r, unicode.Hiragana, unicode.Katakana) }) >= 0:
		return "Yu Gothic UI"
	case strings.IndexFunc(s, func(r rune) bool { return unicode.Is(unicode.Hangul, r) }) >= 0:
		return "Malgun Gothic"
	case strings.IndexFunc(s, func(r rune) bool { return unicode.Is(unicode.Han, r) }) >= 0:
		if lang == "zh-Hant" || strings.Contains(s, "繁體中文") {
			return "Microsoft JhengHei UI"
		}
		if lang == "ja" && !strings.Contains(s, "简体中文") {
			return "Yu Gothic UI"
		}
		return "Microsoft YaHei UI"
	default:
		return "Segoe UI"
	}
}

// Rasterize white glyphs into a small, reusable coverage mask. Supersampling
// keeps CJK strokes smooth on 1x displays, even over a remote session where
// the system disables font smoothing. GDI never touches the panel's alpha.
func (s *surface) text(lang string) bool {
	samples := max(1, int(math.Ceil(3/s.scale)))
	var mask buffer
	var maxW, maxH int
	for _, l := range s.labels {
		maxW = max(maxW, s.px(l.x+l.w)-s.px(l.x))
		maxH = max(maxH, s.px(l.y+l.h)-s.px(l.y))
	}
	if !mask.allocate(maxW*samples, maxH*samples) {
		return false
	}
	defer mask.close()
	dc := mask.dc
	fonts := map[textStyle]uintptr{}
	var prior uintptr
	defer func() {
		if prior != 0 {
			selectObject.Call(dc, prior)
		}
		for _, f := range fonts {
			deleteObject.Call(f)
		}
	}()
	gdi.NewProc("SetBkMode").Call(dc, 1)
	setInk.Call(dc, 0xffffff)
	fontFor := func(st textStyle) bool {
		font := fonts[st]
		if font == 0 {
			font, _, _ = createFont.Call(uintptr(-st.height), 0, 0, 0, uintptr(st.weight), 0, 0, 0, 1, 0, 0, 4, 0, uintptr(unsafe.Pointer(wide(st.family))))
			if font == 0 {
				return false
			}
			fonts[st] = font
		}
		old, _, _ := selectObject.Call(dc, font)
		if prior == 0 {
			prior = old
		}
		return true
	}
	for _, l := range s.labels {
		x0, y0 := s.px(l.x), s.px(l.y)
		w, h := s.px(l.x+l.w)-x0, s.px(l.y+l.h)-y0
		if w <= 0 || h <= 0 || x0 < 0 || y0 < 0 || x0+w > s.width || y0+h > s.height {
			return false
		}
		clear(mask.pixels[:mask.width*samples*h])
		bounds := rect{0, 0, int32(w * samples), int32(h * samples)}
		size := int(math.Round(l.size * s.scale * float64(samples)))
		st := textStyle{familyFor(l.value, lang), l.weight, size}
		if st.family == "Segoe UI" && l.weight == 600 {
			st.family = "Segoe UI Semibold"
		}
		if !fontFor(st) {
			return false
		}
		chars, err := syscall.UTF16FromString(l.value)
		if err != nil {
			return false
		}
		ptr := &chars[0]
		count := uintptr(len(chars) - 1)
		flags := uintptr(0x800 | 0x8000 | 0x20 | 4 | l.align)
		if l.h > 54 {
			flags = 0x800 | 0x10 | uintptr(l.align)
		} else {
			var extent point
			measureText.Call(dc, uintptr(unsafe.Pointer(ptr)), count, uintptr(unsafe.Pointer(&extent)))
			if extent.X > bounds.right {
				st.height = max(int(.82*float64(size)), size*int(bounds.right)/int(extent.X)-1)
				if !fontFor(st) {
					return false
				}
			}
		}
		drawText.Call(dc, uintptr(unsafe.Pointer(ptr)), count, uintptr(unsafe.Pointer(&bounds)), flags)
		flush.Call()
		for y := 0; y < h; y++ {
			dst := s.pixels[(y0+y)*s.width+x0 : (y0+y)*s.width+x0+w]
			for x := range dst {
				var coverage uint32
				for sy := 0; sy < samples; sy++ {
					idx := (y*samples+sy)*mask.width + x*samples
					for _, px := range mask.pixels[idx : idx+samples] {
						coverage += px & 255
					}
				}
				if coverage != 0 {
					a := float64(coverage) / float64(samples*samples*255)
					dst[x] = blend(dst[x], l.color, a+.12*a*(1-a))
				}
			}
		}
	}
	return true
}

type buffer struct {
	surface
	dc, bitmap, old uintptr
}

func (b *buffer) create(scale float64) bool {
	b.scale = scale
	return b.allocate(b.px(panelWidth+margin), b.px(panelHeight+margin))
}
func (b *buffer) allocate(w, h int) bool {
	b.width, b.height = w, h
	b.dc, _, _ = createDC.Call(0)
	if b.dc == 0 {
		return false
	}
	header := dibHeader{size: uint32(unsafe.Sizeof(dibHeader{})), width: int32(b.width), height: -int32(b.height), planes: 1, depth: 32}
	var bits *uint32
	b.bitmap, _, _ = createDIB.Call(b.dc, uintptr(unsafe.Pointer(&header)), 0, uintptr(unsafe.Pointer(&bits)), 0, 0)
	if b.bitmap == 0 || bits == nil {
		b.close()
		return false
	}
	b.old, _, _ = selectObject.Call(b.dc, b.bitmap)
	b.pixels = unsafe.Slice(bits, b.width*b.height)
	return true
}
func (b *buffer) close() {
	if b.old != 0 {
		selectObject.Call(b.dc, b.old)
	}
	if b.bitmap != 0 {
		deleteObject.Call(b.bitmap)
	}
	if b.dc != 0 {
		deleteDC.Call(b.dc)
	}
	*b = buffer{}
}

// Share one full-size backing DIB across pages, but resize the actual HWND
// so transparent pixels never cover other windows below a shorter layout.
func (b *buffer) display(hwnd uintptr, pos *point, height int) bool {
	if height <= 0 || height > b.height {
		return false
	}
	origin, size := point{}, point{int32(b.width), int32(height)}
	blendFunction := [4]byte{0, 0, 255, 1}
	ok, _, _ := setLayer.Call(hwnd, 0, uintptr(unsafe.Pointer(pos)), uintptr(unsafe.Pointer(&size)), b.dc,
		uintptr(unsafe.Pointer(&origin)), 0, uintptr(unsafe.Pointer(&blendFunction)), 2)
	return ok != 0
}

func useDarkTheme() bool {
	var key syscall.Handle
	if syscall.RegOpenKeyEx(syscall.HKEY_CURRENT_USER, wide("Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize"), 0, syscall.KEY_QUERY_VALUE, &key) != nil {
		return false
	}
	defer syscall.RegCloseKey(key)
	var value [4]byte
	var kind uint32
	n := uint32(len(value))
	return syscall.RegQueryValueEx(key, wide("AppsUseLightTheme"), nil, &kind, &value[0], &n) == nil && kind == syscall.REG_DWORD && n == 4 && value == [4]byte{}
}
