// Package importer grava o resultado no Firestore com o Admin SDK.
package importer

import (
	"context"
	"fmt"

	"cloud.google.com/go/firestore"
	firebase "firebase.google.com/go/v4"

	"helpix/tools/migrate/internal/parser"
)

func Import(ctx context.Context, projectID, uid string, res *parser.Result) error {
	app, err := firebase.NewApp(ctx, &firebase.Config{ProjectID: projectID})
	if err != nil {
		return err
	}
	client, err := app.Firestore(ctx)
	if err != nil {
		return err
	}
	defer client.Close()

	user := client.Collection("users").Doc(uid)
	bw := client.BulkWriter(ctx)
	var jobs []*firestore.BulkWriterJob
	set := func(collection, id string, data any) error {
		job, err := bw.Set(user.Collection(collection).Doc(id), data)
		if err != nil {
			return fmt.Errorf("%s/%s: %w", collection, id, err)
		}
		jobs = append(jobs, job)
		return nil
	}
	for id, a := range res.Accounts {
		if err := set("accounts", id, a); err != nil {
			return err
		}
	}
	for id, c := range res.Categories {
		if err := set("categories", id, c); err != nil {
			return err
		}
	}
	for _, t := range res.Transactions {
		if err := set("transactions", t.ID, t); err != nil {
			return err
		}
	}
	bw.End()
	for _, j := range jobs {
		if _, err := j.Results(); err != nil {
			return fmt.Errorf("gravação incompleta, rode de novo: %w", err)
		}
	}
	return nil
}
