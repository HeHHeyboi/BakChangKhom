package database

import (
	"context"

	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

func ConnectToClient(uri string) (*mongo.Client, error) {
	client, err := mongo.Connect(options.Client().ApplyURI(uri))
	if err != nil {
		return nil, err
	}
	return client, nil
}

func Disconnect(client *mongo.Client, ctx context.Context) error {
	if ctx == nil {
		ctx = context.TODO()
	}
	return client.Disconnect(ctx)
}
