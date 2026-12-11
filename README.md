# Cofre de Senhas (Flutter — Mobile & Web)

Aplicativo pessoal multiplataforma em **Flutter** para gerenciamento offline de credenciais com arquitetura **Zero-Knowledge**, criptografia autenticada **AES-256-GCM**, derivação de chave **PBKDF2-HMAC-SHA256** e endurecimento de segurança para Android, iOS e Web.

---

## Arquitetura de Segurança

- **Zero senhas fixas no código:** no primeiro acesso o usuário define sua própria senha-mestra (mínimo 8 caracteres, com medidor de entropia em tempo real). A senha-mestra nunca é gravada em texto claro nem enviada para servidores.
- **Criptografia autenticada (AEAD):** todo o cofre é cifrado com **AES-256-GCM** e chave derivada via **PBKDF2-HMAC-SHA256** (`120.000` iterações) com **salt aleatório de 128 bits** e **nonce aleatório de 96 bits inédito** a cada gravação. Qualquer adulteração no arquivo armazenado ou no backup é detectada pela tag de autenticação (MAC).
- **Armazenamento seguro nativo:** utiliza `flutter_secure_storage` (Android Keystore / iOS Keychain / Web Crypto) como camada adicional de defesa em profundidade.
- **Proteção contra força bruta:** bloqueio temporário progressivo (`30s`, `60s`, `120s`) após 5 tentativas incorretas consecutivas, persistido mesmo após reiniciar o app.
- **Bloqueio automático e higiene de memória:**
  - Tranca automaticamente após inatividade configurável (`1`, `2`, `5` ou `10` minutos).
  - Tranca automaticamente ao minimizar o aplicativo no celular (`AppLifecycleState.paused` / `hidden`).
  - Ao trancar, sobrescreve os bytes da chave derivada na memória RAM (`wipe()`) e limpa a lista descriptografada.
- **Limpeza automática da área de transferência:** ao copiar uma senha, a área de transferência é limpa automaticamente após **30 segundos** (caso o conteúdo ainda seja a senha copiada).
- **Backup 100% criptografado:** exportação e importação sempre em envelope JSON cifrado com **AES-256-GCM** (exige senha para gerar e para restaurar — nunca exporta senhas em texto claro).
- **Endurecimento Android:**
  - `FLAG_SECURE` ativo em `MainActivity.kt` (impede capturas de tela e oculta pré-visualização no alternador de apps recentes).
  - `android:allowBackup="false"` e `android:fullBackupContent="false"` em `AndroidManifest.xml` (impede envio do cofre para backups automáticos na nuvem).
  - Operação **100% offline** (sem permissão `INTERNET` no manifesto de produção).

---

## Funcionalidades

- Cadastro, edição, favoritos, categorias (*Geral*, *Trabalho*, *Bancos*, *E-mail*, *Redes Sociais*, *Pessoal*), URL e notas seguras.
- Busca instantânea e filtros por categoria e favoritos.
- **Gerador de senhas criptograficamente seguro (`Random.secure()`)** com controle de tamanho (`8–48`), conjuntos de caracteres, remoção de ambíguos (`0, O, l, 1, I`) e cálculo de entropia em bits.
- **Rotação de senha-mestra:** re-criptografa o cofre inteiro com novo salt e novo nonce.

---

## Estrutura do Projeto

```text
cofre-senhas/
├── lib/
│   ├── main.dart                          # Tema Material 3, ciclo de vida e auto-lock
│   ├── models/
│   │   ├── credential_entry.dart          # Modelo de credencial e categorias
│   │   └── encrypted_envelope.dart        # Envelope versionado PBKDF2 + AES-256-GCM
│   ├── security/
│   │   ├── password_generator.dart        # CSPRNG (Random.secure) e medidor de entropia
│   │   └── vault_crypto.dart              # PBKDF2-HMAC-SHA256 + AES-256-GCM + wipe()
│   ├── services/
│   │   ├── vault_storage.dart             # Armazenamento seguro + mock em memória para testes
│   │   └── vault_controller.dart          # Estado, backoff anti-força bruta, auto-lock e backup
│   └── screens/
│       ├── auth_screen.dart               # Setup de senha-mestra e desbloqueio
│       ├── vault_home_screen.dart         # Interface mobile-first do cofre
│       └── widgets/                       # Editor, Gerador, Backup, Rotação de Chave e Medidor
├── android/                               # Configuração Android com FLAG_SECURE e allowBackup=false
├── ios/                                   # Configuração iOS
├── web/                                   # Configuração Web/PWA
├── test/
│   ├── vault_security_test.dart           # Testes de criptografia, tampering, backoff e backup
│   └── widget_test.dart                   # Teste de fluxo de UI completo
└── .github/workflows/ci.yml               # CI com analyze, testes e build automático de APK
```

---

## Como Executar Localmente

### Pré-requisitos
- Flutter SDK (`stable`, testado em `3.47.9` / Dart `3.13.7`)

### 1. Instalar dependências
```bash
flutter pub get
```

### 2. Executar testes automatizados e análise estática
```bash
flutter analyze
flutter test
```

### 3. Testar na máquina (Web / Chrome com visualização mobile)
```bash
flutter run -d chrome
```
*(No Chrome, pressione `F12` → ícone de celular para simular a tela mobile.)*

### 4. Gerar APK para instalar no celular Android
- **Localmente** (requer Android SDK / Android Studio configurado):
  ```bash
  flutter build apk --release
  ```
  O instalador será gerado em `build/app/outputs/flutter-apk/app-release.apk`.
- **Pelo GitHub Actions (sem precisar do Android Studio local):**
  A cada `git push` na branch `main`, a workflow `Flutter CI & Android APK` compila o APK automaticamente e disponibiliza o artefato **`cofre-senhas-android-apk`** na aba **Actions** do repositório.
