# Helpix Desktop

Wails v3 com React. O Firestore é acessado pelo SDK JavaScript em `frontend/src/data/`; o Go (`services/`) cuida do login pelo navegador e dos diálogos de arquivo.

```powershell
wails3 dev      # desenvolvimento, usando o emulador do Firebase
wails3 build    # gera bin/helpix.exe com frontend/.env.production.local
```

`frontend/bindings/` é gerado a partir de `services/`; não edite à mão. Veja o [README principal](../../README.md) para configurar o Firebase.
