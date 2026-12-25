package main

import (
	"bytes"
	"context"
	"encoding/json"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"sort"
	"strconv"
	"strings"
	"time"
)

// Keep CLI output bounded and private, including on malformed reports.
type agyBuffer []byte

func (b *agyBuffer) Write(p []byte) (int, error) {
	if len(*b)+len(p) > 1<<20 {
		return 0, io.ErrShortBuffer
	}
	*b = append(*b, p...)
	return len(p), nil
}

func fetchAntigravity(parent context.Context) Reading {
	binary := nativeCLI("agy")
	if binary == "" {
		return Reading{Status: "missing"}
	}
	dir, err := os.MkdirTemp("", "agentbar-agy-")
	if err != nil {
		return Reading{Status: "error"}
	}
	defer os.RemoveAll(dir)
	ctx, cancel := context.WithTimeout(parent, 30*time.Second)
	defer cancel()
	run := func(args ...string) ([]byte, int) {
		cmd := exec.CommandContext(ctx, binary, args...)
		hideConsole(cmd)
		cmd.Dir = dir
		cmd.WaitDelay = time.Second
		// Empty working directory and PATH prevent resolving browser helpers
		// and project tools. The signed-out path never invokes the usage command.
		cmd.Env = append(cmd.Environ(), "AGY_CLI_DISABLE_AUTO_UPDATE=true", "PATH="+dir, "BROWSER="+filepath.Join(dir, "disabled"), "CI=true")
		var stdout, stderr agyBuffer
		cmd.Stdout = &stdout
		cmd.Stderr = &stderr
		if args[0] == "login" {
			cmd.Stdout = io.Discard
			cmd.Stderr = io.Discard
		}
		if err := cmd.Run(); err != nil {
			if exit, ok := err.(*exec.ExitError); ok && ctx.Err() == nil {
				return append(stdout, stderr...), exit.ExitCode()
			}
			return nil, -1
		}
		// agy prints help to stderr even on a successful exit.
		if args[0] == "help" {
			return append(stdout, stderr...), 0
		}
		return stdout, 0
	}
	return probeAgy(run)
}

func probeAgy(run func(...string) ([]byte, int)) Reading {
	version, exit := run("--version")
	if exit != 0 {
		return Reading{Status: "error"}
	}
	if !supportsAgyLogin(string(version)) {
		return Reading{Status: "update"}
	}
	// usage was introduced before login --status. Never try a login command
	// on older releases that could interpret unknown switches interactively.
	help, exit := run("help", "login")
	if exit != 0 {
		return Reading{Status: "error"}
	}
	if !bytes.Contains(help, []byte("--status")) {
		return Reading{Status: "update"}
	}
	// --status is non-interactive. agy rejects combining it with --no-browser.
	_, exit = run("login", "--status")
	if exit == 1 {
		return Reading{Status: "login"}
	}
	if exit != 0 {
		return Reading{Status: "error"}
	}
	data, exit := run("usage", "--json")
	if exit == 0 {
		if reading := parseAgy(data, time.Now()); reading.Status != "error" {
			return reading
		}
	}
	message := strings.ToLower(string(data))
	for _, sign := range []string{"invalid_grant", "not signed in", "not logged in", "not logged into", "login required", "unauthenticated", "select login method", "agy login", "accounts.google.com/o/oauth2"} {
		if strings.Contains(message, sign) {
			return Reading{Status: "login"}
		}
	}
	return Reading{Status: "error"}
}

func supportsAgyLogin(version string) bool {
	parts := strings.Split(strings.TrimSpace(version), ".")
	if len(parts) != 3 {
		return false
	}
	var v [3]int
	for i, p := range parts {
		n, err := strconv.Atoi(p)
		if err != nil || n < 0 {
			return false
		}
		v[i] = n
	}
	return v[0] > 1 || v[0] == 1 && (v[1] > 5 || v[1] == 5 && v[2] >= 28)
}

type agyFraction struct {
	Fraction          *float64 `json:"remaining_fraction"`
	RemainingFraction *float64
}
type agyBucket struct {
	agyFraction
	ID, Name, Window, DisplayName, ResetTime string
	Display                                  string `json:"display_name"`
	Reset                                    string `json:"reset_time"`
	Bucket                                   string `json:"bucket_id"`
	BucketID                                 string
	Disabled                                 bool
	Remaining                                struct {
		agyFraction
		Case  string
		Value *float64
	}
}
type agyReport struct {
	Groups []struct {
		Name, DisplayName, Description string
		Display                        string `json:"display_name"`
		Disabled                       bool
		Buckets                        []agyBucket
	}
}

func parseAgy(data []byte, now time.Time) Reading {
	var report struct {
		agyReport
		Status  string
		Code    json.RawMessage
		Command *struct {
			Name string
			Data agyReport
		}
		Summary  *agyReport
		Response json.RawMessage
	}
	fail := Reading{Status: "error"}
	if json.Unmarshal(data, &report) != nil || report.Status != "" && report.Status != "SUCCESS" {
		return fail
	}
	switch strings.ToLower(string(report.Code)) {
	case "", "0", `"0"`, `"ok"`, `"success"`:
	default:
		return fail
	}
	body := report.agyReport
	if cmd := report.Command; cmd != nil {
		if cmd.Name != "usage" || report.Status != "SUCCESS" {
			return fail
		}
		body = cmd.Data
	} else if report.Summary != nil {
		body = *report.Summary
	} else if len(report.Response) > 0 && report.Response[0] == '{' {
		if json.Unmarshal(report.Response, &body) != nil {
			return fail
		}
	}
	if body.Groups == nil {
		return fail
	}
	var main, extra []Window
	for _, group := range body.Groups {
		if group.Disabled {
			continue
		}
		name := strings.ToLower(group.Name + " " + group.Display + " " + group.DisplayName)
		for _, b := range group.Buckets {
			if b.Disabled {
				continue
			}
			fraction := b.Fraction
			if fraction == nil {
				fraction = b.RemainingFraction
			}
			if fraction == nil {
				fraction = b.Remaining.Fraction
			}
			if fraction == nil {
				fraction = b.Remaining.RemainingFraction
			}
			if fraction == nil && b.Remaining.Case == "remainingFraction" {
				fraction = b.Remaining.Value
			}
			if fraction == nil || *fraction < 0 || *fraction > 1 {
				continue
			}
			timestamp := b.ResetTime
			if timestamp == "" {
				timestamp = b.Reset
			}
			reset, _ := time.Parse(time.RFC3339Nano, timestamp)
			if reset.Unix() <= 0 {
				reset = time.Time{}
			} else if !reset.After(now) {
				continue
			}
			key := strings.ToLower(strings.Join([]string{b.Window, b.Name, b.Display, b.DisplayName, b.ID, b.BucketID, b.Bucket}, " "))
			label := ""
			switch {
			case strings.Contains(key, "5h"), strings.Contains(key, "five hour"), strings.Contains(key, "five_hour"), strings.Contains(key, "5-hour"):
				label = "5h"
			case strings.Contains(key, "week"), strings.Contains(key, "7d"):
				label = "week"
			case strings.Contains(key, "month"), strings.Contains(key, "30d"):
				label = "month"
			case strings.Contains(key, "daily"), strings.Contains(key, "24h"):
				label = "day"
			default:
				continue
			}
			w := Window{Label: label, Remaining: 100 * *fraction, Reset: reset}
			// Do not render arbitrary CLI text in the tray. Preserve known extra
			// families separately from the primary Gemini allowance.
			family := name + " " + key
			if strings.Contains(family, "claude") || strings.Contains(family, "gpt") || strings.Contains(family, "3p-") {
				if _, list, found := strings.Cut(strings.ToLower(group.Description), "models within this group:"); found && (strings.Contains(list, "claude") || strings.Contains(list, "gpt")) {
					family = list
				}
				title := "Claude / GPT"
				if strings.Contains(family, "claude") && !strings.Contains(family, "gpt") {
					title = "Claude"
				}
				if strings.Contains(family, "gpt") && !strings.Contains(family, "claude") {
					title = "GPT"
				}
				w.Label = title + " · " + label
				extra = append(extra, w)
			} else if strings.Contains(family, "argon") {
				w.Label = "Gemini 4 Argon · " + label
				extra = append(extra, w)
			} else {
				main = append(main, w)
			}
		}
	}
	if len(main)+len(extra) == 0 {
		return Reading{Status: "pending"}
	}
	sort.SliceStable(main, func(i, j int) bool { return main[i].Label == "5h" && main[j].Label != "5h" })
	return Reading{Windows: append(main, extra...), Updated: now}
}
