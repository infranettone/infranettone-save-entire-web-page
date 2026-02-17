#!/usr/bin/env bash
set -euo pipefail

if ! command -v wget >/dev/null 2>&1; then
  echo "Error: wget no esta instalado."
  echo "Instalalo y vuelve a ejecutar este script."
  exit 1
fi

read -r -p "URL de la web que quieres guardar: " URL
if [[ -z "${URL}" ]]; then
  echo "Error: URL vacia."
  exit 1
fi

if [[ ! "${URL}" =~ ^https?:// ]]; then
  URL="https://${URL}"
fi

if [[ ! "${URL}" =~ ^https?://[^/]+ ]]; then
  echo "Error: URL no valida (${URL})."
  exit 1
fi

BASE_HOST="$(printf '%s' "${URL}" | sed -E 's#^https?://([^/]+).*$#\1#')"
DEFAULT_DIR="web_guardada_${BASE_HOST}_$(date +%Y%m%d_%H%M%S)"

read -r -p "Carpeta destino [${DEFAULT_DIR}]: " OUTPUT_DIR
OUTPUT_DIR="${OUTPUT_DIR:-$DEFAULT_DIR}"

cat <<'TXT'

Alcance de descarga:
1) Solo dominio principal (mas seguro)
2) Dominio principal + dominios extra (CDN, fuentes, etc.)
3) Todos los hosts encontrados (puede tardar mucho y bajar muchisimo contenido)
TXT

read -r -p "Elige opcion [1]: " SCOPE
SCOPE="${SCOPE:-1}"

WGET_SCOPE_ARGS=()
case "${SCOPE}" in
  1)
    WGET_SCOPE_ARGS+=(--domains="${BASE_HOST}")
    ;;
  2)
    read -r -p "Dominios extra separados por comas (ej: cdn.jsdelivr.net,fonts.googleapis.com): " EXTRA_DOMAINS
    EXTRA_DOMAINS="$(printf '%s' "${EXTRA_DOMAINS}" | tr -d '[:space:]')"
    if [[ -n "${EXTRA_DOMAINS}" ]]; then
      WGET_SCOPE_ARGS+=(--span-hosts --domains="${BASE_HOST},${EXTRA_DOMAINS}")
    else
      WGET_SCOPE_ARGS+=(--domains="${BASE_HOST}")
    fi
    ;;
  3)
    WGET_SCOPE_ARGS+=(--span-hosts)
    ;;
  *)
    echo "Opcion no valida."
    exit 1
    ;;
esac

mkdir -p "${OUTPUT_DIR}"

echo
printf 'Iniciando descarga espejo de %s\n' "${URL}"
printf 'Destino: %s\n\n' "${OUTPUT_DIR}"

# --mirror: recursion + timestamp + infinite depth
# --page-requisites: baja recursos necesarios (css/js/img/fonts/etc)
# --convert-links: reescribe enlaces para navegacion local
# --adjust-extension: guarda html con extension .html
wget \
  --mirror \
  --page-requisites \
  --convert-links \
  --adjust-extension \
  --no-parent \
  --execute robots=off \
  --retry-connrefused \
  --waitretry=2 \
  --tries=5 \
  --timeout=20 \
  --continue \
  --directory-prefix="${OUTPUT_DIR}" \
  "${WGET_SCOPE_ARGS[@]}" \
  "${URL}"

echo
printf 'Descarga completada.\n'
printf 'Abre el sitio local desde: %s/%s/\n' "${OUTPUT_DIR}" "${BASE_HOST}"
printf 'Normalmente la entrada principal sera: %s/%s/index.html\n' "${OUTPUT_DIR}" "${BASE_HOST}"
