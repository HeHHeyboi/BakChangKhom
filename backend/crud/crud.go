package crud

import "bak-chang-khom-backend/handler"

type CRUD interface {
	Register(router *handler.Router)
}
