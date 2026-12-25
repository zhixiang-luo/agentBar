package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"
)

func isolatedClaude(t *testing.T) (string, string) {
	t.Helper()
	root := t.TempDir()
	for _, key := range []string{"HOME", "USERPROFILE", "LOCALAPPDATA", "XDG_CACHE_HOME"} {
		t.Setenv(key, root)
	}
	dir := filepath.Join(root, "Claude 用户")
	t.Setenv("CLAUDE_CONFIG_DIR", dir)
	cache, err := claudeCachePath()
	if err != nil || !strings.HasPrefix(cache, root+string(filepath.Separator)) ||
		!strings.HasSuffix(cache, filepath.Join("agentBar", "claude-code.json")) {
		t.Fatalf("cache not isolated: %v", err)
	}
	settings, err := claudeSettingsPath()
	if err != nil || settings != filepath.Join(dir, "settings.json") {
		t.Fatalf("settings not isolated: %v", err)
	}
	return settings, cache
}

func writeClaudeTestFile(t *testing.T, path string, value []byte) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, value, 0600); err != nil {
		t.Fatal(err)
	}
}

func readClaudeTestFile(t *testing.T, path string) []byte {
	t.Helper()
	data, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	return data
}

func TestClaudeCacheAndPrivacy(t *testing.T) {
	_, path := isolatedClaude(t)
	if got := fetchClaude(); got.Status != "setup" {
		t.Fatal(got)
	}
	if err := setClaudeHook(true); err != nil {
		t.Fatal(err)
	}
	if got := fetchClaude(); got.Status != "pending" {
		t.Fatal(got)
	}
	end := time.Now().Add(time.Hour).Unix()
	line := fmt.Sprintf(`{"model":"PRIVATE","session_id":"PRIVATE","rate_limits":{
		"five_hour":{"used_percentage":0,"resets_at":%d,"extra":"PRIVATE"},
		"seven_day":{"used_percentage":23.75,"resets_at":%d},
		"spend_limit":{"used_percentage":90,"currency":"PRIVATE"}}}`, end, end+20000)
	if err := claudeStatusLine(strings.NewReader(line)); err != nil {
		t.Fatal(err)
	}
	data := readClaudeTestFile(t, path)
	for _, unexpected := range []string{"PRIVATE", "session_id", "spend_limit", "model", "extra"} {
		if bytes.Contains(data, []byte(unexpected)) {
			t.Fatalf("cache retained %s", unexpected)
		}
	}
	got := fetchClaude()
	if got.Status != "" || got.Updated.IsZero() || len(got.Windows) != 2 ||
		got.Windows[0].Label != "5h" || got.Windows[0].Remaining != 100 || got.Windows[0].Reset.Unix() != end ||
		got.Windows[1].Label != "week" || got.Windows[1].Remaining != 76.25 || got.Windows[1].Reset.Unix() != end+20000 {
		t.Fatal(got)
	}
	for _, empty := range []string{`{}`, `{"rate_limits":{"five_hour":{"used_percentage":null}}}`} {
		if err := claudeStatusLine(strings.NewReader(empty)); err != nil {
			t.Fatal(err)
		}
	}
	for _, invalid := range []string{
		`{"rate_limits":{"five_hour":{"used_percentage":101}}}`,
		`{"rate_limits":{"seven_day":{"used_percentage":-1}}}`,
		`{"rate_limits":{"seven_day":{"used_percentage":"PRIVATE"}}}`,
		`{"PRIVATE":"value"}{}`, strings.Repeat("PRIVATE", 160000),
	} {
		if err := claudeStatusLine(strings.NewReader(invalid)); !errors.Is(err, errClaudeData) {
			t.Fatalf("expected generic input error, got %v", err)
		}
	}
	if !bytes.Equal(data, readClaudeTestFile(t, path)) {
		t.Fatal("empty or malformed input overwrote previous data")
	}
	var entry claudeCache
	if err := json.Unmarshal(data, &entry); err != nil {
		t.Fatal(err)
	}
	entry.Updated = time.Now().Add(-time.Hour)
	entry.Limits.Five.Reset = time.Now().Add(-time.Minute).Unix()
	data, _ = json.Marshal(entry)
	writeClaudeTestFile(t, path, data)
	got = fetchClaude()
	if got.Status != "stale" || len(got.Windows) != 1 || got.Windows[0].Label != "week" {
		t.Fatal(got)
	}
	entry.Limits.Week.Reset = entry.Limits.Five.Reset
	data, _ = json.Marshal(entry)
	writeClaudeTestFile(t, path, data)
	if got := fetchClaude(); got.Status != "pending" || len(got.Windows) != 0 {
		t.Fatal(got)
	}
	writeClaudeTestFile(t, path, []byte("bad cache"))
	if got := fetchClaude(); got.Status != "error" {
		t.Fatal(got)
	}
	if err := setClaudeHook(false); err != nil || fetchClaude().Status != "setup" {
		t.Fatalf("disabled hook should hide previous data: %v", err)
	}
}

func TestClaudeHookBackupAndRelocation(t *testing.T) {
	path, _ := isolatedClaude(t)
	original := []byte("\uFEFF" + `{"n":9007199254740993,"other":{"feature":true}}`)
	writeClaudeTestFile(t, path, original)
	for i := 0; i < 2; i++ {
		if err := setClaudeHook(true); err != nil || !claudeHookInstalled() {
			t.Fatalf("install: %v", err)
		}
	}
	backups, err := filepath.Glob(filepath.Join(filepath.Dir(path), "settings.json.agentBar-*.bak"))
	if err != nil || len(backups) != 1 || !bytes.Equal(original, readClaudeTestFile(t, backups[0])) {
		t.Fatalf("missing or overwritten backup: %v", err)
	}
	exe, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	old := filepath.Join(filepath.Dir(path), "Old Version", "agentBar-1.0.exe")
	cmd, err := claudeCommand(old)
	if err != nil {
		t.Fatal(err)
	}
	updated := readClaudeTestFile(t, path)
	if !bytes.HasPrefix(updated, []byte("\uFEFF")) {
		t.Fatal("lost original UTF-8 BOM")
	}
	settings, err := claudeObject(updated)
	if err != nil {
		t.Fatal(err)
	}
	settings["statusLine"], _ = json.Marshal(map[string]string{"type": "command", "command": cmd})
	if current, owned := claudeOwnedLine(settings["statusLine"], exe); current || !owned {
		t.Fatal("old executable not recognized")
	}
	data, _ := json.Marshal(settings)
	writeClaudeTestFile(t, path, data)
	if claudeHookInstalled() || fetchClaude().Status != "setup" {
		t.Fatal("obsolete executable needs manual reconnection")
	}
	if err := setClaudeHook(true); err != nil || !claudeHookInstalled() {
		t.Fatalf("relocation: %v", err)
	}
	settings, _ = claudeObject(readClaudeTestFile(t, path))
	settings["new"] = json.RawMessage("true")
	data, _ = json.Marshal(settings)
	writeClaudeTestFile(t, path, data)
	if err := setClaudeHook(false); err != nil || claudeHookInstalled() {
		t.Fatalf("uninstall: %v", err)
	}
	settings, err = claudeObject(readClaudeTestFile(t, path))
	if err != nil || len(settings) != 3 || settings["statusLine"] != nil || string(settings["n"]) != "9007199254740993" ||
		string(settings["new"]) != "true" || settings["other"] == nil {
		t.Fatal("uninstall removed other settings")
	}
}

func TestClaudeHookRefusesModifiedOrForeignSettings(t *testing.T) {
	path, _ := isolatedClaude(t)
	exe, _ := os.Executable()
	cmd, _ := claudeCommand(exe)
	modified, _ := json.Marshal(map[string]any{"statusLine": map[string]any{
		"type": "command", "command": cmd, "padding": 1,
	}})
	for _, data := range []string{
		"", "null", "[]", "{}{}", "{broken", "{\"\xff\": true}",
		`{"statusLine":{"type":"command","command":"other.exe --claude-statusline"}}`,
		`{"statusLine":"other","statusLine":null}`, string(modified),
	} {
		writeClaudeTestFile(t, path, []byte(data))
		for _, enable := range []bool{true, false} {
			if err := setClaudeHook(enable); err == nil || claudeHookInstalled() || string(readClaudeTestFile(t, path)) != data {
				t.Fatal("unsafe change to existing settings")
			}
		}
	}
}

func TestClaudePathsAndQuoting(t *testing.T) {
	isolatedClaude(t)
	t.Setenv("CLAUDE_CONFIG_DIR", "")
	path, err := claudeSettingsPath()
	if err != nil || path != filepath.Join(os.Getenv("HOME"), ".claude", "settings.json") {
		t.Fatal("unexpected default settings path")
	}
	exe := filepath.Join(filepath.Dir(path), "O'Brien & Apps", "agentBar.exe")
	cmd, err := claudeCommand(exe)
	if err != nil || !strings.Contains(cmd, "O''Brien & Apps/agentBar.exe'") ||
		strings.Contains(cmd, "\\") || !strings.Contains(cmd, "OpenStandardInput()") || !strings.Contains(cmd, "WaitForExit()") {
		t.Fatalf("unsafe executable path: %v", err)
	}
	for _, dir := range []string{"$HOME", "\x60echo\x60", "a\nb", "a\"b", "a’b"} {
		if _, err := claudeCommand(filepath.Join(filepath.Dir(path), dir, "agentBar.exe")); err == nil {
			t.Fatal("accepted a shell expansion or quote")
		}
	}
}

// On a Windows runner, AGENTBAR_TEST_EXE points to the actual GUI build. The
// installer uses os.Executable(), so first run this test binary from the future
// installation path. Replace it with the GUI build after setup, leaving the
// generated statusLine command untouched.
func TestWindowsHookCommand(t *testing.T) {
	build := os.Getenv("AGENTBAR_TEST_EXE")
	if runtime.GOOS != "windows" || build == "" {
		t.Skip("requires a Windows build in AGENTBAR_TEST_EXE")
	}
	self, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	if os.Getenv("AGENTBAR_TEST_HOOK_INSTALL") == "1" {
		root := filepath.Dir(filepath.Dir(self))
		rel, err := filepath.Rel(os.TempDir(), root)
		if err != nil || rel == "." || !filepath.IsLocal(rel) ||
			root != os.Getenv("USERPROFILE") || filepath.Join(root, "Claude 用户") != os.Getenv("CLAUDE_CONFIG_DIR") {
			t.Fatal("refusing to install outside the isolated test profile")
		}
		if err := setClaudeHook(true); err != nil || !claudeHookInstalled() {
			t.Fatalf("isolated hook installation failed: %v", err)
		}
		return
	}

	path, cache := isolatedClaude(t)
	root := os.Getenv("USERPROFILE")
	t.Setenv("APPDATA", root)
	exe := filepath.Join(root, "O'Brien & Apps", "agentBar.exe")
	writeClaudeTestFile(t, path, []byte(`{"keep":true}`))
	writeClaudeTestFile(t, exe, readClaudeTestFile(t, self))
	ctx, cancel := context.WithTimeout(context.Background(), time.Minute)
	defer cancel()
	setup := exec.CommandContext(ctx, exe, "-test.run=^TestWindowsHookCommand$")
	setup.Dir = root
	setup.Env = append(os.Environ(), "AGENTBAR_TEST_HOOK_INSTALL=1")
	if out, err := setup.CombinedOutput(); err != nil {
		t.Fatalf("install helper: %v: %s", err, out)
	}
	fields, err := claudeObject(readClaudeTestFile(t, path))
	if err != nil {
		t.Fatal(err)
	}
	current, _ := claudeOwnedLine(fields["statusLine"], exe)
	var line struct{ Command string }
	if !current || json.Unmarshal(fields["statusLine"], &line) != nil {
		t.Fatal("installer did not register the temporary executable")
	}
	writeClaudeTestFile(t, exe, readClaudeTestFile(t, build))
	if _, err := os.Stat(cache); !errors.Is(err, os.ErrNotExist) {
		t.Fatal("test requires an empty cache")
	}

	t.Run("direct", func(t *testing.T) {
		run := exec.CommandContext(ctx, exe, "--claude-statusline")
		run.Dir = root
		run.Stdin = strings.NewReader("{\"rate_limits\":{\"five_hour\":{\"used_percentage\":0}}}")
		if err := run.Run(); err != nil {
			t.Fatalf("direct pipe failed: %v", err)
		}
		if _, err := os.Stat(cache); err != nil {
			t.Fatal("direct status line did not create cache")
		}
	})
	bash := filepath.Join(os.Getenv("ProgramFiles"), "Git", "bin", "bash.exe")
	for i, shell := range []struct {
		name string
		args []string
	}{
		{"powershell.exe", []string{"-NoLogo", "-NoProfile", "-NonInteractive", "-Command"}},
		{bash, []string{"--noprofile", "--norc", "-c"}},
	} {
		t.Run(filepath.Base(shell.name), func(t *testing.T) {
			used := 12.5 + float64(i)
			end := time.Now().Add(time.Hour).Unix()
			input := fmt.Sprintf(`{"session_id":"PRIVATE","rate_limits":{"five_hour":{"used_percentage":%.1f,"resets_at":%d},"seven_day":{"used_percentage":19}}}`, used, end)
			run := exec.CommandContext(ctx, shell.name, append(shell.args, line.Command)...)
			run.Dir = root
			run.Stdin = strings.NewReader(input)
			run.WaitDelay = 5 * time.Second
			output, err := run.CombinedOutput()
			if bytes.Contains(output, []byte("PRIVATE")) {
				t.Fatal("hook echoed stdin")
			}
			if err != nil || len(bytes.TrimSpace(output)) != 0 {
				t.Fatalf("statusLine shell execution failed: %v: %s", err, output)
			}
			data := readClaudeTestFile(t, cache)
			var sample claudeCache
			if json.Unmarshal(data, &sample) != nil || bytes.Contains(data, []byte("PRIVATE")) || sample.Updated.IsZero() {
				t.Fatal("unsafe or unreadable statusLine cache")
			}
			five, week := sample.Limits.Five, sample.Limits.Week
			if five == nil || five.Used == nil || *five.Used != used || five.Reset != end ||
				week == nil || week.Used == nil || *week.Used != 19 {
				t.Fatal("compiled executable did not receive both windows over stdin")
			}
		})
	}
	if err := setClaudeHook(false); err != nil {
		t.Fatal(err)
	}
	fields, err = claudeObject(readClaudeTestFile(t, path))
	if err != nil || len(fields) != 1 || string(fields["keep"]) != "true" {
		t.Fatal("uninstall did not restore the isolated settings")
	}
}
