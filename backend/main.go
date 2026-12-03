package main

import (
	"context"
	"errors"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"bak-chang-khom-backend/database"
	"bak-chang-khom-backend/handler"
)

const docs = "www.mongodb.com/docs/drivers/go/current/"

const DATABASE_NAME = "bak_chang_khom"
const COLLECTION_NAME = "save_datas"

func main() {
	var err error
	uri := GetEnvVar("MONGODB_URI")
	if uri == "" {
		log.Fatal("Set your 'MONGODB_URI' environment variable. " + "See: " + docs + "usage-examples/#environment-variable")
	}
	client, err := database.ConnectToClient(uri)
	if err != nil {
		panic(err)
	}
	defer func() {
		if err := database.Disconnect(client, nil); err != nil {
			panic(err)
		}
	}()

	collection := client.Database(DATABASE_NAME).Collection(COLLECTION_NAME)
	handler := handler.NewHandler()
	handler.SaveDatas = collection

	// Start Server
	StartServer(handler.Mux)
}

func StartServer(mux *http.ServeMux) {
	server := &http.Server{
		Handler:           mux,
		Addr:              ":8081",
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       1 * time.Second,
		WriteTimeout:      1 * time.Second,
		IdleTimeout:       30 * time.Second,
	}
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()
	go func() {
		fmt.Println("Server start at port ", server.Addr)
		if err := server.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			fmt.Fprintf(os.Stderr, "Server Error: %v\n", err)
		}
	}()
	<-ctx.Done()

	shutdownCtx, cancle := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancle()
	if err := server.Shutdown(shutdownCtx); err != nil {
		fmt.Printf("gracefull shutdown failed: %v\n", err)
	}
	fmt.Println("Server stop")
}
