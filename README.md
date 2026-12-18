# Portal Prouni — Aplicativo Flutter + Firebase + Supabase Storage (DSI)

Repositório individual da disciplina de **Desenvolvimento de Sistemas de Informação (DSI — UFRPE)**.

- **Dashboard & API ML integrados (PISI3 — Deploy em nuvem):** https://prouni-pisi3-ml.onrender.com/
- **Repositório de Ciência de Dados (PISI3):** https://github.com/MisaelMarcos/prouni-pisi3-ml

> **Aviso sobre o deploy gratuito (Render):** a API de simulação hospedada no Render entra em suspensão automática após períodos de inatividade. Por isso, a primeira abertura do dashboard ou a primeira simulação no app pode levar **até cerca de 2 minutos** enquanto o servidor desperta — depois disso, as respostas são imediatas.

## Visão Geral
Aplicativo responsivo em **Flutter Web** empacotado em **Docker** e integrado ao **Firebase (Authentication e Cloud Firestore)**, **Supabase Storage** e à **API REST de Machine Learning** publicada no Render, no domínio do **Prouni (Programa Universidade para Todos)**.

## Funcionalidades Implementadas
- **Autenticação (`AuthRepository` + `FirebaseAuthRepository`):** login, cadastro de usuários (com foto de perfil obrigatória) e tela de perfil (edição de nome, UF, foto e logout).
- **Upload e Exibição de Imagens (`StorageRepository` + `SupabaseStorageRepository`):** seleção via **câmera ou galeria**, detecção automática de formato (PNG, JPG, WebP, GIF), prévia local e envio ao **Supabase Storage** somente ao clicar em **Salvar** (no cadastro, perfil e inscrições).
- **Carrossel de Banners (`BannerCarousel` + `BannerItem`):** carregamento dinâmico via `SupabaseStorageRepository.listarBanners()` dos 3 banners em faixa horizontal (`1200×150` PNG) armazenados no bucket público **Supabase Storage** (`fotos/banners/01_prouni.png`, `02_simulador.png` e `03_mapa.png`), instanciados como objetos `BannerItem.fromStorageObject`, com rotação automática (5s), navegação por setas/swipe, indicadores animados e atalhos ao toque para o Simulador de Bolsa e o Mapa de Inscrições (nenhuma imagem fixa local é usada).
- **CRUD Completo com Persistência em Nuvem (`InscricaoRepository` + `FirestoreInscricaoRepository`):** criação, listagem em tempo real com busca/filtros de elegibilidade, visualização detalhada, edição e remoção (por botão ou gesto de **swipe** na listagem).
- **Objeto Composto (Entidade Forte + Coleção de Entidades Fracas):**
  - **Entidade forte:** `InscricaoProuni` (coleção `inscricoes` no Firestore), com cálculo automático de elegibilidade à bolsa.
  - **Coleção de entidades fracas:** `List<OpcaoCurso>` (subcoleção `inscricoes/{id}/opcoes_curso`), com operações atômicas via `WriteBatch` e **exclusão em cascata**.
- **Arquitetura em Camadas:** nenhuma tela acessa Firebase ou Supabase diretamente; conversão explícita entre objetos Dart e JSON (`toMap`/`fromMap`).
- **Simulador de Bolsa (API REST + Gráficos):** tela interativa conectada via REST ao modelo Random Forest + SHAP hospedado em https://prouni-pisi3-ml.onrender.com/predict, exibindo gráfico de rosca, gráfico de barras divergentes com os fatores mais influentes e barra empilhada dos pesos históricos.
- **Mapa de Inscrições (`flutter_map` + OpenStreetMap):** mapa interativo do Brasil exibindo marcadores ao vivo agrupados por UF a partir do Firestore via `InscricaoRepository`, com resumo em tempo real e detalhamento dos candidatos por estado.
- **Testes Unitários:** 17 testes automatizados (`test/inscricao_repository_test.dart`, `test/auth_repository_test.dart` e `test/banner_item_test.dart`).

## Como Executar com Docker (pronto para avaliação)
> **Nota para avaliação acadêmica:** as credenciais públicas de cliente do **Firebase Web**, a **Publishable Key do Supabase Storage** e a URL da **API de ML no Render** já estão pré-configuradas (*hardcoded* como `defaultValue` em `lib/firebase_options.dart`, `lib/repositories/supabase_storage_repository.dart` e `lib/services/simulador_service.dart`) justamente para facilitar a execução imediata pelos professores, sem necessidade de criar arquivo `.env`. Caso deseje usar outro ambiente, todos os valores continuam aceitando sobrescrita via `--dart-define` / `.env` (modelo em `.env.example`).

1. Clone o repositório e suba o container diretamente:
   ```bash
   docker compose up --build -d
   ```
2. Acesse em `http://127.0.0.1:8080` *(caso tenha executado uma versão anterior, use `Ctrl+Shift+R` ou aba anônima para limpar o cache do navegador)*.

*(Ou, se tiver o Flutter SDK instalado localmente, basta rodar `flutter pub get && flutter run -d chrome`).*
