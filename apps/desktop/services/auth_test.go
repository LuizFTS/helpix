package services

import (
	"context"
	"crypto/sha256"
	"encoding/base64"
	"net/http"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
)

func newTestAuth(t *testing.T, callback func(redirect, state string)) *AuthService {
	t.Helper()
	var challenge string
	token := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		sum := sha256.Sum256([]byte(r.FormValue("code_verifier")))
		if r.FormValue("code") != "abc" || base64.RawURLEncoding.EncodeToString(sum[:]) != challenge {
			w.WriteHeader(http.StatusBadRequest)
			_, _ = w.Write([]byte(`{"error":"invalid_grant"}`))
			return
		}
		_, _ = w.Write([]byte(`{"id_token":"tok"}`))
	}))
	t.Cleanup(token.Close)
	return &AuthService{tokenURL: token.URL, openURL: func(raw string) error {
		u, _ := url.Parse(raw)
		q := u.Query()
		challenge = q.Get("code_challenge")
		go callback(q.Get("redirect_uri"), q.Get("state"))
		return nil
	}}
}

func get(raw string) {
	if res, err := http.Get(raw); err == nil {
		res.Body.Close()
	}
}

func TestSignIn(t *testing.T) {
	s := newTestAuth(t, func(redirect, state string) {
		get(redirect + "?code=roubado&state=errado") // deve ser ignorado
		get(redirect + "?code=abc&state=" + state)
	})
	tok, err := s.SignIn(context.Background(), "id", "secret")
	if err != nil || tok != "tok" {
		t.Fatalf("%q, %v", tok, err)
	}
}

func TestSignInDenied(t *testing.T) {
	s := newTestAuth(t, func(redirect, state string) { get(redirect + "?error=access_denied&state=" + state) })
	if _, err := s.SignIn(context.Background(), "id", ""); err == nil || !strings.Contains(err.Error(), "access_denied") {
		t.Fatal(err)
	}
}

func TestSignInCancelled(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	s := newTestAuth(t, func(string, string) { cancel() })
	if _, err := s.SignIn(ctx, "id", ""); err == nil {
		t.Fatal("esperava erro")
	}
}
