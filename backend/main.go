package main

import (
	"context"
	"encoding/json"
	"fmt"
	"log"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

const docs = "www.mongodb.com/docs/drivers/go/current/"

func main() {
	uri := GetEnvVar("MONGODB_URI")
	if uri == "" {
		log.Fatal("Set your 'MONGODB_URI' environment variable. " + "See: " + docs + "usage-examples/#environment-variable")
	}
	client, err := mongo.Connect(options.Client().ApplyURI(uri))
	if err != nil {
		panic(err)
	}

	defer func() {
		if err := client.Disconnect(context.TODO()); err != nil {
			panic(err)
		}
	}()

	collection := client.Database("sample_mflix").Collection("movies")
	title := "Back to the Future"
	var result bson.M
	err = collection.FindOne(context.TODO(), bson.M{"title": title}).Decode(&result)
	if err != nil {
		panic(err)
	}
	if err == mongo.ErrNoDocuments {
		fmt.Printf("No document was found with the title %s\n", title)
		return
	}

	jsonData, err := json.MarshalIndent(result, "", "    ")
	if err != nil {
		panic(err)
	}
	fmt.Printf("%s\n", jsonData)
	// mux := http.NewServeMux()

	// server := &http.Server{
	// 	Handler:           mux,
	// 	Addr:              ":8081",
	// 	ReadHeaderTimeout: 200 * time.Millisecond, // small here to test; use ~5s in prod
	// 	ReadTimeout:       1 * time.Second,
	// 	WriteTimeout:      1 * time.Second,
	// 	IdleTimeout:       30 * time.Second,
	// }
	// ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	// defer stop()

	// go func() {
	// 	fmt.Println("Server start at port ", server.Addr)
	// 	if err := server.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
	// 		fmt.Fprintf(os.Stderr, "Server Error: %v\n", err)
	// 	}
	// }()

	// <-ctx.Done()
	// fmt.Println("shutdown signal received")

	// shutdownCtx, cancle := context.WithTimeout(context.Background(), 10*time.Second)
	// defer cancle()
	// if err := server.Shutdown(shutdownCtx); err != nil {
	// 	fmt.Printf("gracefull shutdown failed: %v\n", err)
	// }
	// fmt.Println("Server stop")
}
