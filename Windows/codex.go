package main

import (
	"context"
	"encoding/json"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strconv"
	"strings"
	"time"
)

// Launch only native executables. npm exposes a codex.cmd shim but includes
// the same native binary in its platform package.
func nativeCLI(name string) string {
	if runtime.GOOS != "windows" {
		if path, err := exec.LookPath(name); err == nil && filepath.IsAbs(path) {
			return path
		}
		return ""
	}
	if path, err := exec.LookPath(name + ".exe"); err == nil && filepath.IsAbs(path) {
		return path
	}
	home, _ := os.UserHomeDir()
	candidates := []string{filepath.Join(home, ".local", "bin", name+".exe"), filepath.Join(os.Getenv("LOCALAPPDATA"), "Microsoft", "WinGet", "Links", name+".exe")}
	if name == "codex" {
		candidates = append(candidates, filepath.Join(home, ".codex", "bin", "codex.exe"))
		roots := []string{filepath.Join(os.Getenv("APPDATA"), "npm")}
		if shim, err := exec.LookPath("codex.cmd"); err == nil {
			roots = append(roots, filepath.Dir(shim))
		}
		for _, root := range roots {
			candidates = append(candidates, codexNpmPaths(root, runtime.GOARCH)...)
		}
	}
	for _, path := range candidates {
		if filepath.IsAbs(path) {
			if fi, err := os.Stat(path); err == nil && fi.Mode().IsRegular() {
				return path
			}
		}
	}
	return ""
}

func codexNpmPaths(root, architecture string) []string {
	platform, target := "win32-x64", "x86_64-pc-windows-msvc"
	if architecture == "arm64" {
		platform, target = "win32-arm64", "aarch64-pc-windows-msvc"
	}
	pkg := filepath.Join("node_modules", "@openai", "codex-"+platform)
	base := filepath.Join(root, "node_modules", "@openai", "codex")
	var paths []string
	for _, dir := range []string{filepath.Join(base, pkg), filepath.Join(root, pkg), base} {
		for _, sub := range []string{"bin", "codex"} {
			paths = append(paths, filepath.Join(dir, "vendor", target, sub, "codex.exe"))
		}
	}
	return paths
}

func fetchCodex(parent context.Context) Reading {
	binary := nativeCLI("codex")
	if binary == "" {
		return Reading{Status: "missing"}
	}
	ctx, cancel := context.WithTimeout(parent, 25*time.Second)
	defer cancel()
	dir, err := os.MkdirTemp("", "agentbar-codex-")
	if err != nil {
		return Reading{Status: "error"}
	}
	defer os.RemoveAll(dir)
	cmd := exec.CommandContext(ctx, binary, "app-server")
	hideConsole(cmd)
	cmd.Dir = dir
	in, err := cmd.StdinPipe()
	if err != nil {
		return Reading{Status: "error"}
	}
	defer in.Close()
	out, err := cmd.StdoutPipe()
	if err != nil {
		return Reading{Status: "error"}
	}
	defer out.Close()
	if err := cmd.Start(); err != nil {
		return Reading{Status: "error"}
	}
	// Also unblock a read if a descendant inherited the pipe.
	stop := context.AfterFunc(ctx, func() { out.Close() })
	r := readCodexRPC(out, in)
	stop()
	in.Close()
	out.Close()
	timer := time.AfterFunc(500*time.Millisecond, cancel)
	_ = cmd.Wait()
	timer.Stop()
	if parent.Err() != nil {
		return Reading{Status: "error"}
	}
	return r
}

type codexWindow struct {
	Used    *float64 `json:"usedPercent"`
	Minutes int      `json:"windowDurationMins"`
	Reset   int64    `json:"resetsAt"`
}

type codexLimits struct {
	LimitID            string
	Primary, Secondary *codexWindow
}

// Official app-server stdio protocol. One process per refresh, no auth file,
// persistent session, conversation data or model calls.
func readCodexRPC(out io.Reader, in io.Writer) Reading {
	fail := Reading{Status: "error"}
	if _, err := io.WriteString(in, `{"method":"initialize","id":1,"params":{"clientInfo":{"name":"agentbar","title":"agentBar","version":"1"}}}`+"\n"); err != nil {
		return fail
	}
	decoder := json.NewDecoder(io.LimitReader(out, 2<<20))
	nextID := 1
	for {
		var msg struct {
			ID     int
			Method string
			Error  *struct{ Message string }
			Result *struct {
				RateLimits          codexLimits
				RateLimitsByLimitID map[string]codexLimits
			}
		}
		if decoder.Decode(&msg) != nil {
			return fail
		}
		if msg.Method == "account/updated" && nextID == 2 {
			return Reading{Status: "pending"}
		}
		if msg.ID != nextID || msg.Method != "" {
			continue
		}
		if msg.Error != nil {
			reason := strings.ToLower(msg.Error.Message)
			for _, login := range []string{"not logged in", "not authenticated", "unauthenticated", "authentication required", "login required", "sign in", "401"} {
				if strings.Contains(reason, login) {
					return Reading{Status: "login"}
				}
			}
			return fail
		}
		if msg.Result == nil {
			return fail
		}
		if nextID == 1 {
			if _, err := io.WriteString(in, `{"method":"initialized","params":{}}
{"method":"account/rateLimits/read","id":2}
`); err != nil {
				return fail
			}
			nextID = 2
			continue
		}
		limits, ok := msg.Result.RateLimitsByLimitID["codex"]
		if !ok {
			limits = msg.Result.RateLimits
		}
		return limits.reading(time.Now())
	}
}

func (limits codexLimits) reading(now time.Time) Reading {
	if limits.LimitID != "" && limits.LimitID != "codex" {
		return Reading{Status: "pending"}
	}
	var windows []Window
	for i, w := range []*codexWindow{limits.Primary, limits.Secondary} {
		if w == nil || w.Used == nil || *w.Used < 0 || *w.Used > 100 || w.Minutes < 0 {
			continue
		}
		label := []string{"5h", "week"}[i]
		switch w.Minutes {
		case 0:
		case 300:
			label = "5h"
		case 1440:
			label = "day"
		case 10080:
			label = "week"
		case 40320, 41760, 43200, 44640:
			label = "month"
		default:
			label = strconv.Itoa(w.Minutes) + " min"
		}
		var reset time.Time
		if w.Reset != 0 {
			reset = time.Unix(w.Reset, 0)
			if !reset.After(now) || w.Reset >= 253402300800 {
				continue
			}
		}
		windows = append(windows, Window{Label: label, Remaining: 100 - *w.Used, Reset: reset})
	}
	if len(windows) == 0 {
		return Reading{Status: "pending"}
	}
	return Reading{Windows: windows, Updated: now}
}
