func serve(addr string) error {
	mux := http.NewServeMux()
	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if r.Method != "GET" {
			return
		}
		fmt.Fprintln(w, "ok")
	})
	return http.ListenAndServe(addr, mux)
}
