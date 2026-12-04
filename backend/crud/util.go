package crud

import (
	"fmt"
	"net/http"
)

func writeResponse(w http.ResponseWriter, status int, msg string) {
	w.WriteHeader(status)
	fmt.Fprintln(w, msg)
}
