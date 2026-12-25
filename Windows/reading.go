package main

import "time"

type Reading struct {
	Windows []Window
	Updated time.Time
	Status  string
}

type Window struct {
	Label     string
	Remaining float64
	Reset     time.Time
}
