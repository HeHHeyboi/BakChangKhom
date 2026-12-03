package handler

import (
	"net/http"

	"go.mongodb.org/mongo-driver/v2/mongo"
)

type Handler struct {
	Mux       *http.ServeMux
	SaveDatas *mongo.Collection
}

type HandlerMethod = func(http.ResponseWriter, *http.Request)

func NewHandler() Handler {
	return Handler{
		Mux: http.NewServeMux(),
	}
}

func (h Handler) GET(path string, handler HandlerMethod) {
	h.Mux.HandleFunc("GET "+path, handler)
}

func (h Handler) SET(path string, handler HandlerMethod) {
	h.Mux.HandleFunc("SET "+path, handler)
}

func (h Handler) UPDATE(path string, handler HandlerMethod) {
	h.Mux.HandleFunc("UPDATE "+path, handler)
}

func (h Handler) DELETE(path string, handler HandlerMethod) {
	h.Mux.HandleFunc("DELETE "+path, handler)
}
