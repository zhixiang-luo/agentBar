package main

import (
	"context"
	"encoding/json"
	"io"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"
)

func TestCodexRPC(t *testing.T) {
	const stream = `{"id":1,"result":{"platformOs":"windows"}}
{"method":"account/rateLimits/updated","params":{"rateLimits":{}}}
{"id":2,"result":{"rateLimits":{"limitId":"other","primary":{"usedPercent":0}},"rateLimitsByLimitId":{"codex":{"limitId":"codex","primary":{"usedPercent":24.5,"windowDurationMins":300},"secondary":{"usedPercent":100,"windowDurationMins":10080,"resetsAt":4102444800}}}}}`
	var sent strings.Builder
	r := readCodexRPC(strings.NewReader(stream), &sent)
	if r.Status != "" || r.Updated.IsZero() || len(r.Windows) != 2 || r.Windows[0].Label != "5h" || r.Windows[0].Remaining != 75.5 || r.Windows[1].Label != "week" || r.Windows[1].Remaining != 0 || r.Windows[1].Reset.Unix() != 4102444800 {
		t.Fatalf("bad windows: %#v", r)
	}
	calls := strings.Split(strings.TrimSpace(sent.String()), "\n")
	methods := []string{"initialize", "initialized", "account/rateLimits/read"}
	if len(calls) != len(methods) {
		t.Fatal("unexpected RPC count")
	}
	for i, call := range calls {
		var req struct{ Method string }
		if json.Unmarshal([]byte(call), &req) != nil || req.Method != methods[i] {
			t.Fatalf("unexpected method %q", call)
		}
	}
}

func TestCodexRPCInvalidAndStale(t *testing.T) {
	for _, test := range []struct{ response, status string }{
		{`{"id":2,"error":{"message":"Not logged in (test@example.invalid)"}}`, "login"},
		{`{"id":2,"error":{"message":"codex account authentication required to read rate limits"}}`, "login"},
		{`{"id":2,"error":{"message":"network unavailable"}}`, "error"},
		{`{"id":2,"result":{"rateLimits":{"primary":{"usedPercent":50,"resetsAt":1700000000},"secondary":{"usedPercent":101}}}}`, "pending"},
		{`{"id":2,"result":{"rateLimits":{"limitId":"other","primary":{"usedPercent":50}}}}`, "pending"},
		{`{"id":2,"result":{"rateLimits":{"primary":{"windowDurationMins":300}}}}`, "pending"},
		{`{"method":"account/updated"}{"id":2,"result":{"rateLimits":{"primary":{"usedPercent":50}}}}`, "pending"},
		{`{"id":2,"result":{"rateLimits":{"primary":{"usedPercent":0,"windowDurationMins":1440}}}}`, ""},
		{`{"id":2,`, "error"},
	} {
		r := readCodexRPC(strings.NewReader(`{"id":1,"result":{}}`+test.response), io.Discard)
		if r.Status != test.status || test.status != "" && len(r.Windows) > 0 {
			t.Errorf("unexpected status %q, expected %q", r.Status, test.status)
		}
		if test.status == "" && (len(r.Windows) != 1 || r.Windows[0].Label != "day" || r.Windows[0].Remaining != 100) {
			t.Fatal("legacy quota")
		}
	}
}

func TestCodexNpmWindowsPaths(t *testing.T) {
	for arch, target := range map[string]string{"amd64": "x86_64-pc-windows-msvc", "arm64": "aarch64-pc-windows-msvc"} {
		paths := codexNpmPaths("npm", arch)
		if !strings.Contains(paths[0], target) || filepath.Base(paths[0]) != "codex.exe" || !strings.Contains(paths[0], "node_modules") {
			t.Fatalf("unexpected path %q", paths[0])
		}
	}
}

func TestCodexCancellation(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("POSIX test fixture")
	}
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "codex"), []byte("#!/bin/sh\nexec /bin/sleep 15\n"), 0700); err != nil {
		t.Fatal(err)
	}
	t.Setenv("PATH", dir)
	ctx, cancel := context.WithTimeout(context.Background(), 100*time.Millisecond)
	defer cancel()
	start := time.Now()
	if fetchCodex(ctx).Status != "error" || time.Since(start) > 3*time.Second {
		t.Fatal("did not cancel stalled app server")
	}
}
