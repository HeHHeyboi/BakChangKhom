package crud

import (
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"runtime/debug"
)

type M map[string]any

func writeResponse(w http.ResponseWriter, status int, msg string) {
	w.WriteHeader(status)
	fmt.Fprintln(w, msg)
}

func writeJSONResponse(w http.ResponseWriter, status int, obj any) {
	body, err := json.Marshal(obj)
	if err != nil {
		w.WriteHeader(http.StatusInternalServerError)
		fmt.Fprintln(w, "Error: ", err)
		fmt.Fprintln(os.Stderr, "Error: ", err)
		debug.PrintStack()
		return
	}
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	fmt.Fprintln(w, string(body))
}

// writeRawJSONResponse sends a string that already holds JSON (e.g. Save.Raw)
// as-is, instead of encoding it again as a JSON string.
func writeRawJSONResponse(w http.ResponseWriter, status int, raw string) {
	writeJSONResponse(w, status, json.RawMessage(raw))
}

func writeErrorResponse(w http.ResponseWriter, status int, msg string) {
	fmt.Println(msg) // NOTE: Log Error msg
	writeResponse(w, status, msg)
}
