package main

import (
	"context"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"
)

func TestAgyWindows(t *testing.T) {
	const payload = `{"status":"SUCCESS","command":{"name":"usage","data":{"groups":[
 {"name":"Claude and GPT models","description":"Models within this group: Claude","buckets":[{"window":"weekly","remaining_fraction":0.4}]},
 {"display_name":"Gemini Models","buckets":[
 {"bucketId":"gemini-weekly","remaining":{"case":"remainingFraction","value":0.9},"resetTime":"2028-01-01T00:00:00.500Z"},
 {"bucket_id":"gemini-5h","remaining":{"remaining_fraction":0},"reset_time":"1970-01-01T00:00:00Z"},
 {"window":"daily","remaining_fraction":1,"disabled":true},
 {"window":"30d","remaining_fraction":1.1},
 {"window":"week","remaining_fraction":0.1,"reset_time":"2000-01-01T00:00:00Z"}
 ]},
 {"name":"Gemini 4 Argon","buckets":[{"window":"weekly","remainingFraction":0.75}]}
 ]}}}`
	now := time.Unix(1780000000, 0)
	r := parseAgy([]byte(payload), now)
	if r.Status != "" || !r.Updated.Equal(now) || len(r.Windows) != 4 || r.Windows[0].Label != "5h" || r.Windows[0].Remaining != 0 || !r.Windows[0].Reset.IsZero() || r.Windows[1].Remaining != 90 || r.Windows[1].Reset.Nanosecond() != 500000000 || r.Windows[2].Label != "Claude · week" || r.Windows[3].Label != "Gemini 4 Argon · week" {
		t.Fatalf("unexpected windows %#v", r)
	}
}

func TestAgyRejectBadReadings(t *testing.T) {
	for _, invalid := range []string{
		`{"status":"ERROR","groups":[{"buckets":[{"window":"weekly","remaining_fraction":1}]}]}`,
		`{"code":"403","response":{"groups":[{"buckets":[{"window":"weekly","remaining_fraction":1}]}]}}`,
		`{"groups":[{"buckets":[{"window":"weekly","remaining_fraction":false}]}]}`,
		`{"groups":[{"buckets":[{"window":"5h","remaining":{"case":"remainingCount","value":1}}]}]}`,
		`{"groups":[{"buckets":[{"window":"weekly","remaining_fraction":-0.1}]}]}`,
	} {
		if r := parseAgy([]byte(invalid), time.Now()); r.Status == "" || len(r.Windows) > 0 {
			t.Fatalf("accepted invalid data: %v", r)
		}
	}
}

func TestAgyNoInteractiveFallback(t *testing.T) {
	for _, tc := range []struct {
		version, help string
		exit          int
		want          string
		calls         int
	}{
		{"1.5.22", "", 0, "update", 1},
		{"bad version", "", 0, "update", 1},
		{"1.5.28", "--no-browser", 0, "update", 2},
		{"1.6.0", "--status --no-browser", 1, "login", 3},
		{"1.6.0", "--status --no-browser", -1, "error", 3},
		{"1.6.0", "--status --no-browser", 0, "login", 4},
	} {
		count := 0
		r := probeAgy(func(args ...string) ([]byte, int) {
			count++
			switch strings.Join(args, " ") {
			case "--version":
				return []byte(tc.version), 0
			case "help login":
				return []byte(tc.help), 0
			case "login --status":
				return nil, tc.exit
			case "usage --json":
				return []byte("invalid_grant: test@example.invalid"), 1
			default:
				t.Fatal("unexpected command")
				return nil, -1
			}
		})
		if count != tc.calls || r.Status != tc.want {
			t.Fatalf("%d calls, got %q expected %q", count, r.Status, tc.want)
		}
	}
}

func TestAgyProbeEnvironment(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("POSIX test fixture")
	}
	dir := t.TempDir()
	script := `#!/bin/sh
[ "$AGY_CLI_DISABLE_AUTO_UPDATE" = true ] && [ "$BROWSER" = "$PATH/disabled" ] && [ -d "$PATH" ] || exit 3
case "$*" in
"--version") echo "1.6.1" ;;
"help login") echo "--status --no-browser" >&2 ;;
"login --status") exit 0 ;;
"usage --json") echo '{"groups":[{"buckets":[{"window":"weekly","remaining_fraction":0.8}]}]}' ;;
*) exit 4 ;;
esac
`
	if err := os.WriteFile(filepath.Join(dir, "agy"), []byte(script), 0700); err != nil {
		t.Fatal(err)
	}
	t.Setenv("PATH", dir)
	got := fetchAntigravity(context.Background())
	if got.Status != "" || len(got.Windows) != 1 || got.Windows[0].Remaining != 80 {
		t.Fatalf("unexpected reading: %#v", got)
	}
}
