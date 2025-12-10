package main

import (
	"fmt"
	"log"
	"net/http"
	"time"
)

func main() {
	http.HandleFunc("/api/time", func(w http.ResponseWriter, r *http.Request) {
		log.Printf("Request from %s\n", r.RemoteAddr)
		fmt.Fprintf(w, "{\"time\": \"%s\"}", time.Now().Format(time.RFC3339))

		// Simulate load
		end := time.Now().Add(time.Second)
		i := 0
		for time.Now().Before(end) {
			i++
		}
	})

	http.ListenAndServe(":8080", nil)
}
