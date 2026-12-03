package handler

import (
	"net/http"
)

type Router struct {
	mux *http.ServeMux
}

func NewRouter() *Router {
	return &Router{
		mux: http.NewServeMux(),
	}
}

func (r *Router) ServeHTTP(w http.ResponseWriter, req *http.Request) { r.mux.ServeHTTP(w, req) }

func (r *Router) Handle(method, path string, h http.HandlerFunc) {
	r.mux.HandleFunc(method+" "+path, h)
}

func (r *Router) GET(path string, h http.HandlerFunc)    { r.Handle(http.MethodGet, path, h) }
func (r *Router) POST(path string, h http.HandlerFunc)   { r.Handle(http.MethodPost, path, h) }
func (r *Router) PUT(path string, h http.HandlerFunc)    { r.Handle(http.MethodPut, path, h) }
func (r *Router) PATCH(path string, h http.HandlerFunc)  { r.Handle(http.MethodPatch, path, h) }
func (r *Router) DELETE(path string, h http.HandlerFunc) { r.Handle(http.MethodDelete, path, h) }
