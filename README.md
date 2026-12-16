# Portal Prouni — Aplicativo Flutter + Firebase (DSI)

Repositório individual da disciplina de **Desenvolvimento de Sistemas de Informação (DSI — UFRPE)**.

## Visão Geral
Aplicativo em **Flutter Web** empacotado em **Docker** e integrado ao **Firebase (Authentication e Cloud Firestore)** no domínio do **Prouni (Programa Universidade para Todos)**, integrado ao estudo de Ciência de Dados desenvolvido em [prouni-pisi3-ml](https://github.com/MisaelMarcos/prouni-pisi3-ml).

## Funcionalidades Implementadas
- **Autenticação (`AuthRepository` + `FirebaseAuthRepository`):** login, cadastro de usuários e tela de perfil (edição de nome/UF e logout).
- **CRUD Completo com Persistência em Nuvem (`InscricaoRepository` + `FirestoreInscricaoRepository`):** criação, listagem em tempo real com busca/filtros de elegibilidade, visualização detalhada, edição e remoção (por botão ou gesto de **swipe** na listagem).
- **Objeto Composto (Entidade Forte + Coleção de Entidades Fracas):**
  - Entidade forte: `InscricaoProuni` (coleção `inscricoes` no Firestore), com cálculo automático de elegibilidade à bolsa.
  - Coleção de entidades fracas: `List<OpcaoCurso>` (subcoleção `inscricoes/{id}/opcoes_curso`), com operações atômicas via `WriteBatch` e **exclusão em cascata**.
- **Arquitetura em Camadas:** nenhuma tela acessa o Firebase diretamente; conversão explícita entre objetos Dart e JSON (`toMap`/`fromMap`).
- **Simulador de Bolsa:** tela interativa integrada à API FastAPI de PISI3 (`POST /predict`), exibindo gráfico de rosca de probabilidades, gráfico de barras divergentes com os fatores mais influentes e barra empilhada dos pesos históricos.
- **Testes Unitários:** 12 testes automatizados (`test/inscricao_repository_test.dart` e `test/auth_repository_test.dart`).

## Como Executar com Docker
1. Copie `.env.example` para `.env` e preencha as 6 credenciais Web do seu projeto no Firebase Console (*Configurações do Projeto → Seus aplicativos → Web*):
   ```env
   FIREBASE_API_KEY=...
   FIREBASE_APP_ID=...
   FIREBASE_MESSAGING_SENDER_ID=...
   FIREBASE_PROJECT_ID=...
   FIREBASE_AUTH_DOMAIN=...
   FIREBASE_STORAGE_BUCKET=...
   ```
2. No Firebase Console, ative **Authentication (E-mail/senha)** e crie o **Firestore Database**.
3. Suba o container:
   ```bash
   docker compose up --build -d
   ```
4. Acesse em `http://127.0.0.1:8080`.
   *(Para testar o Simulador de Bolsa ao vivo, suba também o serviço `pisi3-api` na porta `8000` a partir do repositório `prouni-pisi3-ml`).*
