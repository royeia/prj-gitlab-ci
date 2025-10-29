# Como Usar Este CI/CD Centralizado

Este projeto contém a configuração de CI/CD centralizada para todos os microserviços BDN.

## Para Microserviços (Projetos que vão USAR este CI/CD)

### Opção 1: Inclusão Completa (Recomendado)

Substitua o `.gitlab-ci.yml` do seu microserviço por:

```yaml
# Inclui pipeline centralizada do projeto bdn-gitlab-ci
include:
  - project: 'bdn/bdn-gitlab-ci'
    ref: main
    file: '.gitlab-ci.yml'
```

### Opção 2: Inclusão Seletiva

Se quiser apenas jobs específicos:

```yaml
include:
  # Apenas changelog em develop
  - project: 'bdn/bdn-gitlab-ci'
    ref: main
    file: '.gitlab/ci/jobs/changelog-develop.yml'

  # Apenas release em homolog
  - project: 'bdn/bdn-gitlab-ci'
    ref: main
    file: '.gitlab/ci/jobs/release-homolog.yml'
```

### Opção 3: Inclusão + Extensão

Se quiser adicionar jobs próprios além dos centralizados:

```yaml
# Inclui pipeline centralizada
include:
  - project: 'bdn/bdn-gitlab-ci'
    ref: main
    file: '.gitlab-ci.yml'

# Adiciona stages próprios
stages:
  - analyze
  - build       # novo stage
  - test        # novo stage
  - release

# Jobs próprios do projeto
build_app:
  stage: build
  script:
    - mvn clean package

test_app:
  stage: test
  script:
    - mvn test
```

## Variáveis Necessárias

Configure estas variáveis em **Settings > CI/CD > Variables** de cada microserviço:

### Para Changelog e Release (obrigatórias):

| Variável | Tipo | Descrição |
|----------|------|-----------|
| `PRIVATE_TOKEN` | Variable (masked) | Token com permissão de escrita no repositório |
| `PROJECT_ID` | Variable | ID do projeto no GitLab (ex: 123) |

**Nota:** `CI_API_V4_URL` já é fornecido automaticamente pelo GitLab.

### Para Sync de Templates (apenas no bdn-gitlab-ci):

| Variável | Tipo | Descrição |
|----------|------|-----------|
| `SYNC_TOKEN` | Variable (masked) | Token com permissão nos microserviços |
| `MICROSERVICES_LIST` | Variable | Lista separada por espaço: `bdn/repo1 bdn/repo2` |

## Como Obter o PROJECT_ID

1. Acesse o projeto no GitLab
2. Vá em **Settings > General**
3. O ID está no topo da página em "Project ID"

## Como Criar o PRIVATE_TOKEN

1. Acesse **Settings > Access Tokens** do projeto
2. Crie um token com scopes:
   - `api`
   - `write_repository`
3. Salve o token gerado

## Branches Suportadas

- **develop**: Regenera CHANGELOG.md automaticamente
- **homolog**: Cria tags RC e congela CHANGELOG.md

## Estrutura dos Scripts

```
.gitlab/
├── ci/
│   ├── stages.yml              # Estágios da pipeline
│   ├── workflow.yml            # Regras de quando executar
│   ├── variables.yml           # Variáveis globais
│   ├── jobs/
│   │   ├── changelog-develop.yml    # Job de changelog
│   │   └── release-homolog.yml      # Job de release
│   └── scripts/
│       ├── changelog-functions.sh   # Funções reutilizáveis
│       └── version-functions.sh     # Funções de versionamento
```

## Troubleshooting

### Erro: "changelog-functions.sh: No such file or directory"

**Causa**: O projeto está tentando executar scripts locais que não existem.

**Solução**: Use `include: project:` conforme documentado acima, não copie os arquivos.

### Erro: "PRIVATE_TOKEN ausente"

**Causa**: Variável não configurada no projeto.

**Solução**: Configure a variável em Settings > CI/CD > Variables.

### Erro: "pom.xml não encontrado"

**Causa**: O job de release espera encontrar `pom.xml` na raiz.

**Solução**: Certifique-se que o projeto usa Maven ou adapte o script de versionamento.
