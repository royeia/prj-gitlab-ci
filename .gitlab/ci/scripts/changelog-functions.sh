#!/usr/bin/env bash
# Funções compartilhadas para geração de CHANGELOG

# Retorna a data/hora atual no fuso UTC-03:00
now_tz() {
  date -u -d '-3 hours' +'%Y-%m-%d %H:%M:%S UTC-03:00'
}

# Gera link para commit no GitLab
link_commit() {
  local hash="$1"
  if [ -n "${CI_PROJECT_URL:-}" ]; then
    printf "%s/-/commit/%s" "$CI_PROJECT_URL" "$hash"
  else
    printf "%s" "$hash"
  fi
}

# Sanitiza corpo do commit: quebra->espaço, normaliza espaços e remove '#'
sanitize_body() {
  tr '\n' ' ' | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//' | tr -d '#'
}

# Filtra apenas merges cujo DESTINO seja develop (qualquer origem)
# Aceita padrões comuns de mensagem de merge:
# - "Merge branch 'xxx' into 'develop'"
# - "Merge branch 'xxx' into develop"
# - "Merge pull request ... into develop"
# - "Merge ... into develop)"
merges_to_develop() {
  local RANGE="$1"
  git log --merges --pretty=format:'%H%x1F%s%x1F%b' ${RANGE} 2>/dev/null \
    | awk -F $'\x1F' '
        {
          subj=$2
          if (subj ~ / into '\''?develop'\''?\)?$/ || subj ~ /^Merge pull request .* into develop$/) {
            print $0
          }
        }' || true
}

# Normaliza repositório local
normalize_repo() {
  local branch="$1"
  git fetch --all --tags --prune
  git fetch origin "${branch}" || true
  git checkout -B "${branch}" "origin/${branch}" || git checkout -B "${branch}"
}

# Configura usuário git para commits
setup_git_user() {
  git config user.name  "${GITLAB_USER_NAME:-CI Bot}"
  git config user.email "${GITLAB_USER_EMAIL:-ci-bot@example.com}"
}

# Configura remote com autenticação
setup_git_remote() {
  git remote set-url origin "https://oauth2:${PRIVATE_TOKEN:-token-not-required}@${CI_SERVER_HOST}/${CI_PROJECT_PATH}.git"
}
