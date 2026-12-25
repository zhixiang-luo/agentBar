package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"io"
	"os"
	"path/filepath"
	"strings"
	"time"
	"unicode/utf8"
)

// Only the two subscription windows cross the boundary into the on-disk cache.
// A nil percentage means the field is absent. Zero is a valid reading.
type claudeLimit struct {
	Used  *float64 `json:"used_percentage"`
	Reset int64    `json:"resets_at,omitempty"`
}

type claudeLimits struct {
	Five *claudeLimit `json:"five_hour,omitempty"`
	Week *claudeLimit `json:"seven_day,omitempty"`
}

type claudeCache struct {
	Updated time.Time    `json:"updated"`
	Limits  claudeLimits `json:"rate_limits"`
}

var (
	errClaudeData = errors.New("invalid Claude Code quota data")
	errClaudeHook = errors.New("cannot safely update Claude Code statusLine")
)

func claudeCachePath() (string, error) {
	dir, err := os.UserCacheDir()
	if err != nil {
		return "", err
	}
	return filepath.Join(dir, "agentBar", "claude-code.json"), nil
}

func (l *claudeLimits) validate() error {
	for _, slot := range []**claudeLimit{&l.Five, &l.Week} {
		w := *slot
		if w == nil || w.Used == nil {
			*slot = nil
			continue
		}
		if *w.Used < 0 || *w.Used > 100 || w.Reset < 0 || w.Reset > 253402300799 {
			return errClaudeData
		}
	}
	return nil
}

func claudeStatusLine(r io.Reader) error {
	// Never echo stdin or propagate JSON errors containing parts of the input.
	const maxBytes = 1 << 20
	data, err := io.ReadAll(io.LimitReader(r, maxBytes+1))
	var input struct {
		Limits claudeLimits `json:"rate_limits"`
	}
	if err != nil || len(data) > maxBytes || json.Unmarshal(bytes.TrimPrefix(data, []byte("\uFEFF")), &input) != nil || input.Limits.validate() != nil {
		return errClaudeData
	}
	if input.Limits.Five == nil && input.Limits.Week == nil {
		// Startup events lack rate_limits. Keep the previous timestamp intact.
		return nil
	}
	path, err := claudeCachePath()
	if err != nil {
		return err
	}
	if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil {
		return err
	}
	out, err := json.Marshal(claudeCache{Updated: time.Now().UTC(), Limits: input.Limits})
	if err != nil {
		return errClaudeData
	}
	return replaceClaudeFile(path, out, nil)
}

func fetchClaude() Reading {
	if !claudeHookInstalled() {
		return Reading{Status: "setup"}
	}
	path, err := claudeCachePath()
	if err != nil {
		return Reading{Status: "error"}
	}
	file, err := os.Open(path)
	if errors.Is(err, os.ErrNotExist) {
		return Reading{Status: "pending"}
	}
	if err != nil {
		return Reading{Status: "error"}
	}
	defer file.Close()
	var cache claudeCache
	now := time.Now()
	data, err := io.ReadAll(io.LimitReader(file, 4097))
	if err != nil || len(data) > 4096 || json.Unmarshal(data, &cache) != nil ||
		cache.Updated.IsZero() || cache.Updated.After(now.Add(time.Minute)) || cache.Limits.validate() != nil {
		return Reading{Status: "error"}
	}
	out := Reading{Updated: cache.Updated}
	add := func(label string, w *claudeLimit) {
		if w == nil {
			return
		}
		var reset time.Time
		if w.Reset != 0 {
			reset = time.Unix(w.Reset, 0)
			if !reset.After(now) {
				return
			}
		}
		out.Windows = append(out.Windows, Window{Label: label, Remaining: 100 - *w.Used, Reset: reset})
	}
	add("5h", cache.Limits.Five)
	add("week", cache.Limits.Week)
	if len(out.Windows) == 0 {
		out.Status = "pending"
	} else if now.Sub(out.Updated) > 10*time.Minute {
		out.Status = "stale"
	}
	return out
}

func claudeSettingsPath() (string, error) {
	dir := os.Getenv("CLAUDE_CONFIG_DIR")
	if dir == "" {
		home, err := os.UserHomeDir()
		if err != nil {
			return "", err
		}
		dir = filepath.Join(home, ".claude")
	}
	if !filepath.IsAbs(dir) {
		return "", errClaudeHook
	}
	return filepath.Join(dir, "settings.json"), nil
}

// Git Bash and PowerShell both accept this outer command. Pass the input on
// stdin, never as a process argument. Avoid interpolation by either shell.
const (
	// Explicitly redirect the raw pipe. Windows PowerShell can detach a GUI
	// program or discard its stdin when invoking it as a native pipeline stage.
	// Get-Variable keeps the command free of shell-specific dollar expansions.
	procRef      = "(Get-Variable agentBarProcess -ValueOnly)"
	claudePrefix = "powershell.exe -NoLogo -NoProfile -NonInteractive -Command \"" +
		"Set-Variable agentBarProcess ([Diagnostics.Process]::new()); " +
		procRef + ".StartInfo.FileName = '"
	claudeSuffix = "'; " +
		procRef + ".StartInfo.Arguments = '--claude-statusline'; " +
		procRef + ".StartInfo.UseShellExecute = [bool]0; " +
		procRef + ".StartInfo.RedirectStandardInput = [bool]1; " +
		"[void]" + procRef + ".Start(); " +
		"[Console]::OpenStandardInput().CopyTo(" + procRef + ".StandardInput.BaseStream); " +
		procRef + ".StandardInput.Close(); " + procRef + ".WaitForExit(); exit " + procRef + ".ExitCode\""
)

func claudeCommand(exe string) (string, error) {
	exe = filepath.ToSlash(exe)
	if !filepath.IsAbs(exe) || strings.ContainsAny(exe, "\"$\x60\r\n\x00‘’‚‛“”„‟") {
		return "", errClaudeHook
	}
	return claudePrefix + strings.ReplaceAll(exe, "'", "''") + claudeSuffix, nil
}

// Require the exact command shape agentBar writes. Only a change in executable
// location is eligible for an explicit rebind after an upgrade.
func claudeOwnedLine(raw json.RawMessage, exe string) (current, owned bool) {
	fields, err := claudeObject(raw)
	if err != nil || len(fields) != 2 {
		return false, false
	}
	var kind, command string
	if json.Unmarshal(fields["type"], &kind) != nil || kind != "command" ||
		json.Unmarshal(fields["command"], &command) != nil {
		return false, false
	}
	expected, err := claudeCommand(exe)
	if err != nil {
		return false, false
	}
	if command == expected {
		return true, true
	}
	path, ok := strings.CutPrefix(command, claudePrefix)
	if !ok {
		return false, false
	}
	path, ok = strings.CutSuffix(path, claudeSuffix)
	if !ok {
		return false, false
	}
	path = strings.ReplaceAll(path, "''", "'")
	old, err := claudeCommand(path)
	name := strings.ToLower(filepath.Base(path))
	sameApp := strings.EqualFold(name, filepath.Base(exe)) ||
		(strings.HasPrefix(name, "agentbar-") && strings.HasSuffix(name, ".exe")) || name == "agentbar.exe"
	if !sameApp || err != nil || command != old {
		return false, false
	}
	return strings.EqualFold(path, filepath.ToSlash(exe)), true
}

// settings.json may contain arbitrary extension settings, including large
// numbers. Keep their JSON values intact and reject ambiguous duplicate keys.
func claudeObject(data []byte) (map[string]json.RawMessage, error) {
	if !utf8.Valid(data) {
		return nil, errClaudeHook
	}
	// Windows PowerShell 5.1 writes a UTF-8 BOM with -Encoding UTF8.
	dec := json.NewDecoder(bytes.NewReader(bytes.TrimPrefix(data, []byte("\uFEFF"))))
	if tok, err := dec.Token(); err != nil || tok != json.Delim('{') {
		return nil, errClaudeHook
	}
	fields := make(map[string]json.RawMessage)
	for dec.More() {
		tok, err := dec.Token()
		key, ok := tok.(string)
		if err != nil || !ok || fields[key] != nil {
			return nil, errClaudeHook
		}
		var raw json.RawMessage
		if dec.Decode(&raw) != nil {
			return nil, errClaudeHook
		}
		fields[key] = raw
	}
	if tok, err := dec.Token(); err != nil || tok != json.Delim('}') || dec.Decode(new(any)) != io.EOF {
		return nil, errClaudeHook
	}
	return fields, nil
}

func readClaudeSettings(path string) ([]byte, error) {
	info, err := os.Lstat(path)
	if errors.Is(err, os.ErrNotExist) {
		return nil, nil
	}
	if err != nil || !info.Mode().IsRegular() {
		return nil, errClaudeHook
	}
	return os.ReadFile(path)
}

func claudeHookInstalled() bool {
	path, err := claudeSettingsPath()
	if err != nil {
		return false
	}
	data, err := readClaudeSettings(path)
	if err != nil {
		return false
	}
	fields, err := claudeObject(data)
	if err != nil {
		return false
	}
	exe, err := os.Executable()
	if err != nil {
		return false
	}
	current, _ := claudeOwnedLine(fields["statusLine"], exe)
	return current
}

func setClaudeHook(enable bool) error {
	path, err := claudeSettingsPath()
	if err != nil {
		return err
	}
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	previous, err := readClaudeSettings(path)
	if err != nil {
		return err
	}
	fields := make(map[string]json.RawMessage)
	if previous != nil {
		if fields, err = claudeObject(previous); err != nil {
			return err
		}
	}
	if line, exists := fields["statusLine"]; exists {
		current, owned := claudeOwnedLine(line, exe)
		if !owned {
			return errClaudeHook
		}
		if enable && current {
			return nil
		}
	} else if !enable {
		return nil
	}
	if enable {
		command, err := claudeCommand(exe)
		if err != nil {
			return err
		}
		fields["statusLine"], err = json.Marshal(map[string]string{"type": "command", "command": command})
		if err != nil {
			return errClaudeHook
		}
	} else {
		delete(fields, "statusLine")
	}
	next, err := json.MarshalIndent(fields, "", "  ")
	if err != nil {
		return errClaudeHook
	}
	if bytes.HasPrefix(previous, []byte("\uFEFF")) {
		next = append([]byte("\uFEFF"), next...)
	}
	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0700); err != nil {
		return err
	}
	if previous != nil {
		if _, err := writeClaudeTemp(dir, "settings.json.agentBar-*.bak", previous); err != nil {
			return err
		}
	}
	return replaceClaudeFile(path, append(next, '\n'), func() bool {
		latest, err := readClaudeSettings(path)
		return err == nil && (latest == nil) == (previous == nil) && bytes.Equal(latest, previous)
	})
}

func writeClaudeTemp(dir, pattern string, data []byte) (string, error) {
	file, err := os.CreateTemp(dir, pattern)
	if err != nil {
		return "", err
	}
	_, err = file.Write(data)
	if closeErr := file.Close(); err == nil {
		err = closeErr
	}
	if err != nil {
		os.Remove(file.Name())
		return "", err
	}
	return file.Name(), nil
}

func replaceClaudeFile(path string, data []byte, unchanged func() bool) error {
	tmp, err := writeClaudeTemp(filepath.Dir(path), ".agentBar-*.tmp", data)
	if err != nil {
		return err
	}
	defer os.Remove(tmp)
	if unchanged != nil && !unchanged() {
		return errClaudeHook
	}
	return os.Rename(tmp, path)
}
