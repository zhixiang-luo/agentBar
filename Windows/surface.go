package main

import (
	"bytes"
	_ "embed"
	"image"
	"image/draw"
	"image/png"
	"math"
)

// Add the Explorer icon and version metadata to packaged builds. This tool
// runs at build time only. The runtime and unit tests use the standard library.
//go:generate go run github.com/tc-hib/go-winres@v0.3.3 make --arch amd64,arm64 --in winres.json

// The tray icon and the mark in the panel share the same small, transparent asset.
//
//go:embed tray.png
var iconPNG []byte
var brand = loadMark()

func loadMark() *image.RGBA {
	src, err := png.Decode(bytes.NewReader(iconPNG))
	if err != nil {
		return nil
	}
	dst := image.NewRGBA(src.Bounds())
	draw.Draw(dst, dst.Bounds(), src, image.Point{}, draw.Src)
	return dst
}

// Coordinates are device-independent. The window is a top-down 32-bit DIB
// with premultiplied BGRA pixels. All geometric primitives are antialiased.
// Text is composed in one pass using Windows' font selection and shaping.
type ink uint32 // 0xRRGGBB
type box struct{ x, y, w, h float64 }

func (b box) contains(x, y float64) bool { return b.x <= x && x < b.x+b.w && b.y <= y && y < b.y+b.h }
func (b box) inset(d float64) box        { return box{b.x + d, b.y + d, b.w - 2*d, b.h - 2*d} }

type caption struct {
	box
	value  string
	size   float64
	weight int
	color  ink
	align  int
}

const (
	left = iota
	center
	right
)

type surface struct {
	width, height int
	scale         float64
	pixels        []uint32
	labels        []caption
}

func (s *surface) px(x float64) int { return int(math.Round((x + margin) * s.scale)) }

func mix(c, d ink, t float64) ink {
	f := func(shift uint) ink {
		a, b := float64(c>>shift&255), float64(d>>shift&255)
		return ink(a+(b-a)*t+0.5) << shift
	}
	return f(16) | f(8) | f(0)
}
func blend(dst uint32, c ink, opacity float64) uint32 {
	if opacity >= 1 {
		return 0xff000000 | uint32(c)
	}
	if opacity <= 0 {
		return dst
	}
	a := uint32(opacity*255 + .5)
	channel := func(shift uint) uint32 {
		return (((uint32(c)>>shift&255)*a + (dst>>shift&255)*(255-a) + 127) / 255) << shift
	}
	return (a+((dst>>24)*(255-a)+127)/255)<<24 | channel(16) | channel(8) | channel(0)
}

func (s *surface) round(b box, r float64, c ink) { s.fill(b, r, c, 1) }
func (s *surface) fill(b box, r float64, c ink, opacity float64) {
	if b.w <= 0 || b.h <= 0 {
		return
	}
	left, top := float64(s.px(b.x)), float64(s.px(b.y))
	right, bottom := float64(s.px(b.x+b.w)), float64(s.px(b.y+b.h))
	radius := min(r*s.scale, (right-left)/2, (bottom-top)/2)
	l, t, rr, bb := left+radius, top+radius, right-radius, bottom-radius
	for y := max(0, int(top)); y < min(s.height, int(bottom)); y++ {
		dy := max(0, t-float64(y)-.5, float64(y)+.5-bb)
		row := s.pixels[y*s.width : (y+1)*s.width]
		for x := max(0, int(left)); x < min(s.width, int(right)); x++ {
			a := opacity
			if dy > 0 {
				if dx := max(l-float64(x)-.5, float64(x)+.5-rr); dx > 0 {
					a *= min(1, radius+.5-math.Sqrt(dx*dx+dy*dy))
				}
			}
			if a >= 1 {
				row[x] = 0xff000000 | uint32(c)
			} else if a > 0 {
				row[x] = blend(row[x], c, a)
			}
		}
	}
}
func (s *surface) line(x1, y1, x2, y2, width float64, c ink) {
	k := s.scale
	x1, y1, x2, y2 = (margin+x1)*k, (margin+y1)*k, (margin+x2)*k, (margin+y2)*k
	r := width*k*.5 + .5
	vx, vy := x2-x1, y2-y1
	v2 := max(vx*vx+vy*vy, 1e-9)
	for y := max(0, int(min(y1, y2)-r)); y < min(s.height, int(max(y1, y2)+r+1)); y++ {
		for x := max(0, int(min(x1, x2)-r)); x < min(s.width, int(max(x1, x2)+r+1)); x++ {
			dx, dy := float64(x)+.5-x1, float64(y)+.5-y1
			p := min(1, max(0, (dx*vx+dy*vy)/v2))
			dx, dy = dx-p*vx, dy-p*vy
			i := y*s.width + x
			s.pixels[i] = blend(s.pixels[i], c, r-math.Sqrt(dx*dx+dy*dy))
		}
	}
}
func (s *surface) path(width float64, c ink, xy ...float64) {
	for i := 2; i < len(xy); i += 2 {
		s.line(xy[i-2], xy[i-1], xy[i], xy[i+1], width, c)
	}
}
func (s *surface) arc(x, y, rx, ry, start, end, width float64, c ink) {
	prevX, prevY := x+math.Cos(start)*rx, y+math.Sin(start)*ry
	n := int(math.Ceil(math.Abs(end-start)*max(rx, ry)*s.scale/3)) + 1
	for i := 1; i <= n; i++ {
		t := start + (end-start)*float64(i)/float64(n)
		nx, ny := x+rx*math.Cos(t), y+ry*math.Sin(t)
		s.line(prevX, prevY, nx, ny, width, c)
		prevX, prevY = nx, ny
	}
}
func (s *surface) label(b box, text string, size float64, weight int, c ink, align int) {
	if text != "" {
		s.labels = append(s.labels, caption{b, text, size, weight, c, align})
	}
}

// Four subpixel samples keep the mark clear at fractional display scales.
func (s *surface) mark(src *image.RGBA, x, y, size float64) {
	if src == nil {
		return
	}
	x0, y0, x1, y1 := s.px(x), s.px(y), s.px(x+size), s.px(y+size)
	b := src.Bounds()
	sample := func(i, extent int, u float64) int { return int((float64(i) + u) / float64(extent) * float64(b.Dx())) }
	for j := max(y0, 0); j < min(s.height, y1); j++ {
		for i := max(x0, 0); i < min(s.width, x1); i++ {
			var red, green, blue, alpha uint32
			for _, u := range []float64{.25, .75} {
				for _, v := range []float64{.25, .75} {
					r, g, b, a := src.RGBAAt(sample(i-x0, x1-x0, u), sample(j-y0, y1-y0, v)).RGBA()
					red += r
					green += g
					blue += b
					alpha += a
				}
			}
			if alpha != 0 {
				c := ink(red*255/alpha)<<16 | ink(green*255/alpha)<<8 | ink(blue*255/alpha)
				idx := j*s.width + i
				s.pixels[idx] = blend(s.pixels[idx], c, float64(alpha)/(4*65535))
			}
		}
	}
}

// The shell is opaque. Only calculate the blurred edge outside it.
func (s *surface) shadow(height float64) {
	r := 21 * s.scale
	l, t := float64(s.px(21)), float64(s.px(24))
	rr, bb := float64(s.px(panelWidth-21)), float64(s.px(height-18))
	for y := 0; y < min(s.height, s.px(height+margin)); y++ {
		dy := max(0, t-float64(y), float64(y)-bb)
		for x := 0; x < s.width; x++ {
			if dy == 0 && x >= s.px(0) && x < s.px(panelWidth) {
				x = s.px(panelWidth) - 1
				continue
			}
			dx := max(0, l-float64(x), float64(x)-rr)
			dist := max(0, (math.Sqrt(dx*dx+dy*dy)-r)/s.scale)
			if dist < 15 {
				fade := 1 - dist/15
				s.pixels[y*s.width+x] = blend(0, 0x0b1829, .15*fade*fade)
			}
		}
	}
}
