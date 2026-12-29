package services

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/url"
	"strings"
	"time"

	"github.com/wailsapp/wails/v3/pkg/application"
)

const (
	googleAuthURL  = "https://accounts.google.com/o/oauth2/v2/auth"
	googleTokenURL = "https://oauth2.googleapis.com/token"
	loginTimeout   = 3 * time.Minute
)

// AuthService faz o login do Google no navegador do sistema, com retorno em
// localhost e PKCE. O Google bloqueia OAuth dentro de webviews.
type AuthService struct {
	// Substituíveis nos testes; vazios usam o Google e o navegador padrão.
	authURL, tokenURL string
	openURL           func(string) error
}

// SignIn devolve o ID token do Google, que o React troca por uma sessão do Firebase.
func (s *AuthService) SignIn(ctx context.Context, clientID, clientSecret string) (string, error) {
	if clientID == "" {
		return "", errors.New("VITE_GOOGLE_DESKTOP_CLIENT_ID não configurado")
	}
	ctx, cancel := context.WithTimeout(ctx, loginTimeout)
	defer cancel()

	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		return "", err
	}
	redirect := fmt.Sprintf("http://%s/callback", listener.Addr())
	state, verifier := randomToken(), randomToken()

	type outcome struct {
		code string
		err  error
	}
	done := make(chan outcome, 1)
	mux := http.NewServeMux()
	mux.HandleFunc("/callback", func(w http.ResponseWriter, r *http.Request) {
		q := r.URL.Query()
		// Um state errado não encerra o login: pode ser outra página chamando a porta.
		if subtle.ConstantTimeCompare([]byte(q.Get("state")), []byte(state)) != 1 {
			http.Error(w, "Pedido inválido.", http.StatusBadRequest)
			return
		}
		out := outcome{code: q.Get("code")}
		message := "Login concluído. Você já pode voltar ao Helpix."
		if out.code == "" {
			out.err = fmt.Errorf("login não autorizado: %s", q.Get("error"))
			message = "Login cancelado. Volte ao Helpix para tentar de novo."
		}
		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		fmt.Fprintf(w, `<!doctype html><title>Helpix</title><p style="font:16px sans-serif;margin:3rem">%s</p>`, message)
		select {
		case done <- out:
		default:
		}
	})
	server := &http.Server{Handler: mux, ReadHeaderTimeout: 5 * time.Second}
	go func() { _ = server.Serve(listener) }()
	defer func() {
		// Encerramento suave: dá tempo de a página de confirmação chegar ao navegador.
		stop, cancelStop := context.WithTimeout(context.Background(), time.Second)
		defer cancelStop()
		_ = server.Shutdown(stop)
	}()

	challenge := sha256.Sum256([]byte(verifier))
	open := s.openURL
	if open == nil {
		open = application.Get().Browser.OpenURL
	}
	if err := open(or(s.authURL, googleAuthURL) + "?" + url.Values{
		"client_id":             {clientID},
		"redirect_uri":          {redirect},
		"response_type":         {"code"},
		"scope":                 {"openid email profile"},
		"state":                 {state},
		"code_challenge":        {base64.RawURLEncoding.EncodeToString(challenge[:])},
		"code_challenge_method": {"S256"},
		"prompt":                {"select_account"},
	}.Encode()); err != nil {
		return "", fmt.Errorf("não foi possível abrir o navegador: %w", err)
	}

	select {
	case <-ctx.Done():
		return "", errors.New("o login expirou ou foi cancelado")
	case out := <-done:
		if out.err != nil {
			return "", out.err
		}
		return s.exchange(ctx, clientID, clientSecret, out.code, verifier, redirect)
	}
}

func (s *AuthService) exchange(ctx context.Context, clientID, clientSecret, code, verifier, redirect string) (string, error) {
	form := url.Values{
		"client_id":     {clientID},
		"client_secret": {clientSecret},
		"code":          {code},
		"code_verifier": {verifier},
		"grant_type":    {"authorization_code"},
		"redirect_uri":  {redirect},
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, or(s.tokenURL, googleTokenURL), strings.NewReader(form.Encode()))
	if err != nil {
		return "", err
	}
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	res, err := http.DefaultClient.Do(req)
	if err != nil {
		return "", err
	}
	defer res.Body.Close()
	var body struct {
		IDToken string `json:"id_token"`
		Error   string `json:"error"`
	}
	if err := json.NewDecoder(io.LimitReader(res.Body, 1<<20)).Decode(&body); err != nil {
		return "", fmt.Errorf("resposta inesperada do Google: %w", err)
	}
	if res.StatusCode != http.StatusOK || body.IDToken == "" {
		return "", fmt.Errorf("o Google recusou o login: %s", or(body.Error, res.Status))
	}
	return body.IDToken, nil
}

func randomToken() string {
	b := make([]byte, 32)
	_, _ = rand.Read(b) // crypto/rand nunca devolve erro desde o Go 1.24
	return base64.RawURLEncoding.EncodeToString(b)
}

func or(a, b string) string {
	if a != "" {
		return a
	}
	return b
}
