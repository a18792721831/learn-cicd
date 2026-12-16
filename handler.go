package main

import (
	"encoding/json"
	"net/http"
	"strconv"
)

// version is overridden at build time: -ldflags "-X main.version=<sha>".
var version = "dev"

func newMux() *http.ServeMux {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /health", handleHealth)
	mux.HandleFunc("GET /add", handleAdd)
	return mux
}

func handleHealth(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]string{"status": "ok", "version": version})
}

// handleAdd returns a+b, e.g. GET /add?a=1&b=2 -> {"sum":3}.
func handleAdd(w http.ResponseWriter, r *http.Request) {
	a, errA := strconv.Atoi(r.URL.Query().Get("a"))
	b, errB := strconv.Atoi(r.URL.Query().Get("b"))
	if errA != nil || errB != nil {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "a and b must be integers"})
		return
	}
	writeJSON(w, http.StatusOK, map[string]int{"sum": Add(a, b)})
}

// Add is kept separate from the handler so it can be unit-tested directly.
func Add(a, b int) int {
	return a + b
}

func writeJSON(w http.ResponseWriter, status int, body any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(body)
}

// Clamp limits v to the range [lo, hi].
func Clamp(v, lo, hi int) int {
	if v < lo {
		return lo
	}
	if v > hi {
		return hi
	}
	return v
}
