# Portal Prouni — Aplicativo Flutter + Firebase + Supabase Storage (DSI)

Repositório individual da disciplina de **Desenvolvimento de Sistemas de Informação (DSI — UFRPE)**.

- **Dashboard & API ML integrados (PISI3 — Deploy em nuvem):** https://prouni-pisi3-ml.onrender.com/
- **Repositório de Ciência de Dados (PISI3):** https://github.com/MisaelMarcos/prouni-pisi3-ml

## Visão Geral
Aplicativo responsivo em **Flutter Web** empacotado em **Docker** e integrado ao **Firebase (Authentication e Cloud Firestore)**, **Supabase Storage** e à **API REST de Machine Learning** publicada no Render, no domínio do **Prouni (Programa Universidade para Todos)**.

## Funcionalidades Implementadas
- **Autenticação (`AuthRepository` + `FirebaseAuthRepository`):** login, cadastro de usuários (com foto de perfil obrigatória) e tela de perfil (edição de nome, UF, foto e logout).
- **Upload e Exibição de Imagens (`StorageRepository` + `SupabaseStorageRepository`):** seleção via **câmera ou galeria**, detecção automática de formato (PNG, JPG, WebP, GIF), prévia local e envio ao **Supabase Storage** somente ao clicar em **Salvar** (no cadastro, perfil e inscrições).
- **CRUD Completo com Persistência em Nuvem (`InscricaoRepository` + `FirestoreInscricaoRepository`):** criação, listagem em tempo real com busca/filtros de elegibilidade, visualização detalhada, edição e remoção (por botão ou gesto de **swipe** na listagem).
- **Objeto Composto (Entidade Forte + Coleção de Entidades Fracas):**
  - **Entidade forte:** `InscricaoProuni` (coleção `inscricoes` no Firestore), com cálculo automático de elegibilidade à bolsa.
  - **Coleção de entidades fracas:** `List<OpcaoCurso>` (subcoleção `inscricoes/{id}/opcoes_curso`), com operações atômicas via `WriteBatch` e **exclusão em cascata**.
- **Arquitetura em Camadas:** nenhuma tela acessa Firebase ou Supabase diretamente; conversão explícita entre objetos Dart e JSON (`toMap`/`fromMap`).
- **Simulador de Bolsa (API REST + Gráficos):** tela interativa conectada via REST ao modelo Random Forest + SHAP hospedado em https://prouni-pisi3-ml.onrender.com/predict, exibindo gráfico de rosca, gráfico de barras divergentes com os fatores mais influentes e barra empilhada dos pesos históricos.
- **Mapa de Inscrições (`flutter_map` + OpenStreetMap):** mapa interativo do Brasil exibindo marcadores ao vivo agrupados por UF a partir do Firestore via `InscricaoRepository`, com resumo em tempo real e detalhamento dos candidatos por estado.
- **Testes Unitários:** 12 testes automatizados (`test/inscricao_repository_test.dart` e `test/auth_repository_test.dart`).

## Como Executar com Docker
1. Copie `.env.example` para `.env` e preencha as credenciais do Firebase e do Supabase:
   ```env
   FIREBASE_API_KEY=...
   FIREBASE_APP_ID=...
   FIREBASE_MESSAGING_SENDER_ID=...
   FIREBASE_PROJECT_ID=...
   FIREBASE_AUTH_DOMAIN=...
   FIREBASE_STORAGE_BUCKET=...
   ML_API_URL=https://prouni-pisi3-ml.onrender.com
   SUPABASE_URL=...
   SUPABASE_ANON_KEY=...
   SUPABASE_BUCKET=fotos
   ```
2. No Firebase Console, ative **Authentication (E-mail/senha)** e crie o **Firestore Database**.
3. No Supabase, crie o bucket público `fotos` com política de acesso liberada.
4. Suba o container:
   ```bash
   docker compose up --build -d
   ```
5. Acesse em `http://127.0.0.1:8080`.
