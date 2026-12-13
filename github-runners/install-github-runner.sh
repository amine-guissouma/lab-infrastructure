#!/usr/bin/env bash

set -Eeuo pipefail

# ==================================================
# 0. PARAMETRES
# ==================================================

if [[ $# -ne 2 ]]; then
    echo "Usage: $0 GITHUB_USER GITHUB_REPO"
    echo "Exemple: $0 amine-guissouma lab-back-django"
    exit 1
fi

GITHUB_USER="$1"
GITHUB_REPO="$2"

SERVICE_USER="vmadmin"
BASE_DIR="/home/vmadmin/actions-runner"

DOWNLOAD_DIR="${BASE_DIR}/downloaded"
TEMP_ROOT="${BASE_DIR}/temps"
RUNNERS_ROOT="${BASE_DIR}/runner"

# Validation des paramètres
if [[ ! "$GITHUB_USER" =~ ^[A-Za-z0-9-]+$ ]] ||
   [[ ! "$GITHUB_REPO" =~ ^[A-Za-z0-9_.-]+$ ]]; then
    echo "[ERREUR] Paramètres GitHub invalides."
    exit 1
fi

# Correspondance entre dépôt et dossier local
case "$GITHUB_REPO" in
    lab-front-react_old_save)
        RUNNER_DIR_NAME="lab-front-react"
        ;;
    *)
        RUNNER_DIR_NAME="$GITHUB_REPO"
        ;;
esac

RUNNER_NAME="${GITHUB_REPO}-runner-01"
REPO_URL="https://github.com/${GITHUB_USER}/${GITHUB_REPO}"

RUNNER_DIR="${RUNNERS_ROOT}/${RUNNER_DIR_NAME}"
TEMP_DIR="${TEMP_ROOT}/${RUNNER_DIR_NAME}"

# ==================================================
# 1. FONCTIONS
# ==================================================

log() {
    echo
    echo "[$(date '+%H:%M:%S')] $1"
}

error() {
    echo "[ERREUR] $1" >&2
    exit 1
}

cleanup() {
    unset RUNNER_TOKEN 2>/dev/null || true
    rm -rf -- "$TEMP_DIR"
}

# ==================================================
# 2. VERIFICATIONS INITIALES
# ==================================================

log "Verification de l'environnement"

[[ "$(whoami)" == "$SERVICE_USER" ]] ||
    error "Execute ce script avec vmadmin."

command -v gh >/dev/null 2>&1 ||
    error "GitHub CLI n'est pas installe."

gh auth status >/dev/null 2>&1 ||
    error "Authentification GitHub necessaire."

GITHUB_ACCOUNT=$(gh api user --jq '.login') ||
    error "Impossible de recuperer le compte GitHub."

[[ "$GITHUB_ACCOUNT" == "$GITHUB_USER" ]] ||
    error "Compte connecte incorrect : $GITHUB_ACCOUNT"

log "Compte GitHub : $GITHUB_ACCOUNT"

# ==================================================
# 3. VERIFICATION DU DEPOT
# ==================================================

log "Verification du depot GitHub"

REPO_JSON=$(gh api "repos/${GITHUB_USER}/${GITHUB_REPO}") ||
    error "Depot GitHub inaccessible."

ADMIN_PERMISSION=$(echo "$REPO_JSON" | jq -r '.permissions.admin')

[[ "$ADMIN_PERMISSION" == "true" ]] ||
    error "Les droits administrateur sont necessaires."

# ==================================================
# 4. VERIFICATION DES DOUBLONS
# ==================================================

log "Verification des runners existants sur GitHub"

EXISTING_RUNNER=$(gh api \
    "repos/${GITHUB_USER}/${GITHUB_REPO}/actions/runners" \
    --jq ".runners[] | select(.name == \"${RUNNER_NAME}\") | .name")

[[ -z "$EXISTING_RUNNER" ]] ||
    error "Le runner ${RUNNER_NAME} existe deja sur GitHub."

[[ ! -e "${RUNNER_DIR}/.runner" ]] ||
    error "Un runner est deja configure dans ${RUNNER_DIR}."

[[ ! -d "$RUNNER_DIR" ]] ||
    [[ -z "$(ls -A "$RUNNER_DIR")" ]] ||
    error "Le dossier du runner n'est pas vide."

# ==================================================
# 5. CREATION DE L'ARCHITECTURE
# ==================================================

log "Creation de l'architecture"

mkdir -p "$DOWNLOAD_DIR"
mkdir -p "$TEMP_DIR"
mkdir -p "$RUNNER_DIR"

# ==================================================
# 6. TELECHARGEMENT DE L'ARCHIVE
# ==================================================

log "Telechargement du runner GitHub"

gh release download \
    --repo actions/runner \
    --pattern 'actions-runner-linux-x64-*.tar.gz' \
    --dir "$TEMP_DIR" ||
    error "Echec du telechargement."

ARCHIVE_TEMP=$(find "$TEMP_DIR" \
    -maxdepth 1 \
    -type f \
    -name 'actions-runner-linux-x64-*.tar.gz' \
    -print -quit)

[[ -n "$ARCHIVE_TEMP" ]] ||
    error "Archive introuvable."

ARCHIVE_NAME=$(basename "$ARCHIVE_TEMP")
ARCHIVE_PATH="${DOWNLOAD_DIR}/${ARCHIVE_NAME}"

mv -f "$ARCHIVE_TEMP" "$ARCHIVE_PATH"

log "Archive conservee : $ARCHIVE_PATH"

# ==================================================
# 7. EXTRACTION
# ==================================================

log "Extraction dans le dossier du runner"

tar -xzf "$ARCHIVE_PATH" -C "$RUNNER_DIR"

[[ -x "${RUNNER_DIR}/config.sh" ]] ||
    error "config.sh introuvable apres extraction."

# ==================================================
# 8. INSTALLATION DES DEPENDANCES
# ==================================================

log "Installation des dependances systeme"

sudo "${RUNNER_DIR}/bin/installdependencies.sh"

# ==================================================
# 9. TOKEN GITHUB
# ==================================================

log "Generation du token d'enregistrement"

RUNNER_TOKEN=$(gh api \
    --method POST \
    "repos/${GITHUB_USER}/${GITHUB_REPO}/actions/runners/registration-token" \
    --jq '.token') ||
    error "Impossible de generer le token."

[[ -n "$RUNNER_TOKEN" ]] ||
    error "Token d'enregistrement vide."

trap cleanup EXIT

# ==================================================
# 10. CONFIGURATION DU RUNNER
# ==================================================

log "Configuration du runner"

cd "$RUNNER_DIR"

./config.sh \
    --unattended \
    --url "$REPO_URL" \
    --token "$RUNNER_TOKEN" \
    --name "$RUNNER_NAME" \
    --labels "self-hosted,linux,x64,${GITHUB_REPO}" \
    --work _work

unset RUNNER_TOKEN

# ==================================================
# 11. SERVICE SYSTEMD
# ==================================================

log "Installation du service systemd"

sudo ./svc.sh install "$SERVICE_USER"

log "Demarrage du service"

sudo ./svc.sh start

# ==================================================
# 12. VERIFICATION
# ==================================================

log "Verification du runner sur GitHub"

RUNNER_STATUS=""

for attempt in $(seq 1 12); do

    RUNNER_STATUS=$(gh api \
        "repos/${GITHUB_USER}/${GITHUB_REPO}/actions/runners" \
        --jq ".runners[] | select(.name == \"${RUNNER_NAME}\") | .status")

    [[ "$RUNNER_STATUS" == "online" ]] && break

    sleep 5
done

[[ "$RUNNER_STATUS" == "online" ]] ||
    error "Le runner n'est pas Online : ${RUNNER_STATUS:-introuvable}"

# ==================================================
# 13. BILAN
# ==================================================

log "INSTALLATION TERMINEE AVEC SUCCES"

echo "Compte GitHub : $GITHUB_ACCOUNT"
echo "Depot         : $REPO_URL"
echo "Runner        : $RUNNER_NAME"
echo "Dossier       : $RUNNER_DIR"
echo "Archive       : $ARCHIVE_PATH"
echo "Statut        : ONLINE"