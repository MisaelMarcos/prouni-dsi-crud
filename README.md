# Prouni — Sistema CRUD com Objeto Composto (DSI)

Repositório individual da disciplina de **Desenvolvimento de Sistemas de Informação (DSI — UFRPE)**, integrado ao estudo de dados do **Prouni (Programa Universidade para Todos)** desenvolvido em PISI3.

## Arquitetura & Domínio

O sistema implementa um **CRUD completo com Objeto Composto** em **Flutter Web** + **Firebase Cloud Firestore**, utilizando o padrão de composição **Entidade Forte → Coleção de Entidades Fracas**:

- **Entidade Forte (`InscricaoProuni`):** representa a inscrição do candidato no Prouni (`nomeCandidato`, `cpf`, `notaEnem`, `rendaFamiliar`, `sexo`, `raca`, `uf`, `anoConcessao`, `criadoEm`) e calcula automaticamente a elegibilidade (`elegibilidadeBolsa`) com base na referência de salário mínimo de 2021 (R$ 1.100,00):
  - Até 1,5 salário mínimo (`<= R$ 1.650,00`): **Elegível: Bolsa Integral (100%)**
  - Até 3 salários mínimos (`<= R$ 3.300,00`): **Elegível: Bolsa Parcial (50%)**
  - Acima de `R$ 3.300,00`: **Acima do limite de renda**
- **Entidades Fracas (`OpcaoCurso`):** representam as opções de curso escolhidas pelo candidato (`ordemOpcao`, `nomeCurso`, `nomeIes`, `turno`, `modalidade`, `tipoBolsa`).

### Estrutura no Cloud Firestore

```text
inscricoes/{inscricaoId}                       # Documento da Entidade Forte (InscricaoProuni)
└── opcoes_curso/{opcaoId}                     # Subcoleção das Entidades Fracas (OpcaoCurso)
```

- **Criação e Atualização Atômica:** realizadas com `WriteBatch`.
- **Exclusão em Cascata:** ao excluir uma inscrição (`deletarInscricao`), todos os documentos da subcoleção `opcoes_curso` são removidos em conjunto com o documento pai em um único `WriteBatch`.
- **Modo Local (Fallback):** caso as variáveis do Firebase ainda não estejam configuradas, a aplicação inicia automaticamente com `InMemoryInscricaoRepository` (com 2 inscrições de exemplo) e exibe o indicador **Modo Local — Configure .env**.

---

## Como Obter as 6 Chaves do Firebase (sem Firebase CLI)

1. Acesse o [Firebase Console](https://console.firebase.google.com/) e crie (ou selecione) um projeto.
2. No menu lateral, vá em **Criação > Firestore Database** e clique em **Criar banco de dados** (escolha o modo de teste durante o desenvolvimento, ou configure regras adequadas para a coleção `inscricoes`).
3. No ícone de engrenagem (**Configurações do projeto**), role até **Seus aplicativos** e clique no ícone da **Web (`</>`)** para registrar um app Web.
4. No bloco `firebaseConfig` exibido na tela, copie os 6 valores para um arquivo `.env` na raiz deste projeto (a partir de `.env.example`):

```bash
cp .env.example .env
```

Preencha no `.env`:

```env
FIREBASE_API_KEY=...
FIREBASE_APP_ID=...
FIREBASE_MESSAGING_SENDER_ID=...
FIREBASE_PROJECT_ID=...
FIREBASE_AUTH_DOMAIN=...
FIREBASE_STORAGE_BUCKET=...
```

> **Dica:** O arquivo `.env` já está listado no `.gitignore` para evitar exposição acidental das credenciais no repositório.

---

## Como Executar via Docker

Com o Docker instalado e em execução, rode na raiz do projeto (`dsi/`):

```bash
docker compose up --build
```

O build multi-estágio executará automaticamente `flutter pub get`, `flutter test` e `flutter build web --release` injetando as variáveis do `.env` via `--dart-define`, e servirá a aplicação via Nginx em:

- **http://localhost:8080**

> Se o arquivo `.env` não existir ou estiver vazio, o sistema continuará funcionando normalmente em **Modo Local** para demonstração e testes de interface.

---

## Estrutura do Projeto

- `lib/models/` — Entidades `InscricaoProuni` e `OpcaoCurso`
- `lib/repositories/` — Interface `InscricaoRepository`, implementação `FirestoreInscricaoRepository` e fallback `InMemoryInscricaoRepository`
- `lib/screens/` — Telas `HomeScreen`, `InscricaoFormScreen` e `InscricaoDetailScreen`
- `lib/widgets/` — Componentes reutilizáveis (`ElegibilidadeBadge` e diálogo de `OpcaoCurso`)
- `lib/firebase_options.dart` — Leitura das variáveis via `String.fromEnvironment`
- `test/inscricao_repository_test.dart` — Testes unitários de serialização, regras de negócio, CRUD e exclusão em cascata
