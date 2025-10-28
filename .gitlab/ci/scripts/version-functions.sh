#!/usr/bin/env bash
# Funções para extração e manipulação de versão do pom.xml

# Extrai a versão base do pom.xml (sem -SNAPSHOT)
extract_base_version() {
  local POM="$1"

  [ -f "${POM}" ] || { echo "❌ pom.xml não encontrado na raiz." >&2; return 1; }

  local RAW_VER="$(awk '
    BEGIN{inparent=0}
    /<parent>/ {inparent=1}
    /<\/parent>/ {inparent=0; next}
    inparent==0 && match($0, /<version>[[:space:]]*([^<]+)[[:space:]]*<\/version>/, m) { print m[1]; exit }
  ' "${POM}")"

  # Resolve propriedade se necessário
  if echo "${RAW_VER}" | grep -q '^\${[^}]\+}$'; then
    local PROP_NAME="$(printf "%s" "${RAW_VER}" | sed -E 's/^\$\{([^}]+)\}$/\1/')"
    local PROP_VAL="$(awk -v p="${PROP_NAME}" 'match($0, "<"p">[[:space:]]*([^<]+)[[:space:]]*</"p">", m) { print m[1]; exit }' "${POM}")"
    RAW_VER="${PROP_VAL:-${RAW_VER}}"
  fi

  [ -n "${RAW_VER}" ] || { echo "❌ Não foi possível determinar a versão do POM." >&2; return 1; }

  local BASE_VERSION="$(printf "%s" "${RAW_VER}" | sed -E 's/-SNAPSHOT$//' | sed -E 's/^([0-9]+(\.[0-9]+){0,2}).*/\1/')"
  [ -n "${BASE_VERSION}" ] || { echo "❌ Versão base inválida: '${RAW_VER}'" >&2; return 1; }

  echo "${BASE_VERSION}"
}

# Encontra o próximo número RC disponível
get_next_rc_number() {
  local BASE_VERSION="$1"

  local LAST_RC_NUM="$(curl -sS --fail --header "PRIVATE-TOKEN: ${PRIVATE_TOKEN}" \
    --get --data-urlencode "search=${BASE_VERSION}-rc." \
    "${CI_API_V4_URL}/projects/${PROJECT_ID}/repository/tags" \
    | sed -n "s/.*\"name\":\"${BASE_VERSION}-rc\.\\([0-9]\\+\\)\".*/\\1/p" \
    | sort -n | tail -1 || true)"

  echo $(( ${LAST_RC_NUM:-0} + 1 ))
}

# Verifica se uma tag existe
tag_exists() {
  local TAG_NAME="$1"

  curl -sS --header "PRIVATE-TOKEN: ${PRIVATE_TOKEN}" --fail \
    "${CI_API_V4_URL}/projects/${PROJECT_ID}/repository/tags/${TAG_NAME}" >/dev/null 2>&1
}

# Cria uma nova tag via API do GitLab
create_tag() {
  local TAG_NAME="$1"
  local REF_SHA="$2"

  echo "Criando tag '${TAG_NAME}' em '${REF_SHA}'…"
  curl --fail --show-error --silent \
    --request POST \
    --header "PRIVATE-TOKEN: ${PRIVATE_TOKEN}" \
    --data "tag_name=${TAG_NAME}" \
    --data "ref=${REF_SHA}" \
    --data-urlencode "message=Release ${TAG_NAME} [skip ci]" \
    --url "${CI_API_V4_URL}/projects/${PROJECT_ID}/repository/tags"
  echo "✅ Tag criada: ${TAG_NAME}"
}

# Encontra a tag anterior por data de criação
get_previous_tag() {
  local CURRENT_TAG="$1"

  git for-each-ref --format='%(creatordate:iso8601)%09%(refname:short)' refs/tags \
    | sort | awk -F'\t' '{print $2}' \
    | awk -v t="${CURRENT_TAG}" '{a[++n]=$0} END{for(i=1;i<=n;i++){if(a[i]==t && i>1){print a[i-1]; exit}}}' || true
}
