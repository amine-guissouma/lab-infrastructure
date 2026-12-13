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

RUNNERS_ROOT="${BASE_DIR}/runner"
TEMP_ROOT="${BASE_DIR}/temps"

# Validation des paramètres
if [[ ! "$GITHUB_USER" =~ ^[A-Za-z0-9-]+$ ]] ||
   [[ ! "$GITHUB_REPO" =~ ^[A-Za-z0-9_.-]+$ ]]; then
    echo "[ERREUR] Paramètres GitHub invalides."
    exit 1
fi

# Correspondance dépôt / dossier local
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

SERVICE_NAME="actions.runner.${GITHUB_USER}-${GITHUB_REPO}.${RUNNER_NAME}.service"

REMOVE_TOKEN=""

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
    unset REMOVE_TOKEN 2>/dev/null || true
}

trap cleanup EXIT

# ==================================================
# 2. VERIFICATIONS INITIALES
# ==================================================

log "Vérification de l'environnement"

[[ "$(whoami)" == "$SERVICE_USER" ]] ||
    error "Exécute ce script avec vmadmin."

command -v gh >/dev/null 2>&1 ||
    error "GitHub CLI n'est pas installé."

command -v jq >/dev/null 2>&1 ||
    error "jq n'est pas installé."

gh auth status >/dev/null 2>&1 ||
    error "Aucun accès GitHub valide. Connecte-toi avec gh auth login."

GITHUB_ACCOUNT=$(gh api user --jq '.login') ||
    error "Impossible de contacter GitHub."

[[ "$GITHUB_ACCOUNT" == "$GITHUB_USER" ]] ||
    error "Compte connecté incorrect : ${GITHUB_ACCOUNT}"

log "Accès GitHub confirmé : ${GITHUB_ACCOUNT}"

# ==================================================
# 3. VERIFICATION DU DEPOT
# ==================================================

log "Vérification du dépôt GitHub"

REPO_JSON=$(gh api "repos/${GITHUB_USER}/${GITHUB_REPO}") ||
    error "Dépôt GitHub inaccessible."

ADMIN_PERMISSION=$(echo "$REPO_JSON" | jq -r '.permissions.admin')

[[ "$ADMIN_PERMISSION" == "true" ]] ||
    error "Les droits administrateur sont nécessaires."

# ==================================================
# 4. RECHERCHE DU RUNNER SUR GITHUB
# ==================================================

log "Recherche du runner sur GitHub"

RUNNER_INFO=$(gh api --paginate \
    "repos/${GITHUB_USER}/${GITHUB_REPO}/actions/runners" \
    --jq ".runners[] | select(.name == \"${RUNNER_NAME}\") | [.id, .status, .busy] | @tsv")

RUNNER_ID=""
RUNNER_STATUS=""
RUNNER_BUSY=""

if [[ -n "$RUNNER_INFO" ]]; then
    IFS=$'\t' read -r RUNNER_ID RUNNER_STATUS RUNNER_BUSY <<< "$RUNNER_INFO"

    log "Runner trouvé : ${RUNNER_NAME}"
    echo "ID     : ${RUNNER_ID}"
    echo "Statut : ${RUNNER_STATUS}"
    echo "Busy   : ${RUNNER_BUSY}"

    [[ "$RUNNER_BUSY" != "true" ]] ||
        error "Le runner exécute actuellement un job. Suppression annulée."
else
    log "Runner absent de GitHub."
fi

# ==================================================
# 5. VERIFICATION LOCALE
# ==================================================

log "Vérification du dossier local"

if [[ ! -d "$RUNNER_DIR" && -z "$RUNNER_ID" ]]; then
    error "Aucun runner local ou distant trouvé pour ce dépôt."
fi

if [[ -d "$RUNNER_DIR" ]]; then
    echo "Dossier local : $RUNNER_DIR"
else
    echo "Aucun dossier local trouvé."
fi

# ==================================================
# 6. CONFIRMATION
# ==================================================

echo
echo "=========================================="
echo "         SUPPRESSION DU RUNNER"
echo "=========================================="
echo "Compte GitHub : $GITHUB_USER"
echo "Dépôt         : $REPO_URL"
echo "Runner        : $RUNNER_NAME"
echo "Dossier local : $RUNNER_DIR"
echo "Service       : $SERVICE_NAME"
echo
echo "Les éléments suivants seront conservés :"
echo "- Les archives dans downloaded/"
echo "- Les références dans references/"
echo "- Les autres runners"
echo
echo "Pour confirmer, tape exactement : $RUNNER_NAME"
echo "=========================================="

read -r -p "Confirmation : " CONFIRMATION

[[ "$CONFIRMATION" == "$RUNNER_NAME" ]] ||
    error "Confirmation incorrecte. Suppression annulée."

# ==================================================
# 7. GENERATION DU TOKEN DE SUPPRESSION
# ==================================================

if [[ -n "$RUNNER_ID" ]]; then
    log "Génération du token de suppression"

    REMOVE_TOKEN=$(gh api \
        --method POST \
        "repos/${GITHUB_USER}/${GITHUB_REPO}/actions/runners/remove-token" \
        --jq '.token') ||
        error "Impossible de générer le token de suppression."

    [[ -n "$REMOVE_TOKEN" ]] ||
        error "Token de suppression vide."
fi

# ==================================================
# 8. ARRET ET DESINSTALLATION DU SERVICE
# ==================================================

log "Vérification du service systemd"

if [[ -d "$RUNNER_DIR" ]] &&
   [[ -x "${RUNNER_DIR}/svc.sh" ]] &&
   sudo systemctl cat "$SERVICE_NAME" >/dev/null 2>&1; then

    log "Arrêt du service"

    if sudo systemctl is-active --quiet "$SERVICE_NAME"; then
        sudo systemctl stop "$SERVICE_NAME" ||
            error "Impossible d'arrêter le service."
    fi

    log "Désinstallation du service"

    cd "$RUNNER_DIR"

    sudo ./svc.sh uninstall ||
        error "Impossible de désinstaller le service."

else
    log "Aucun service systemd installé pour ce runner."
fi

# ==================================================
# 9. SUPPRESSION DE L'ENREGISTREMENT GITHUB
# ==================================================

if [[ -n "$RUNNER_ID" ]]; then

    log "Suppression de l'enregistrement GitHub"

    if [[ -x "${RUNNER_DIR}/config.sh" ]]; then

        cd "$RUNNER_DIR"

        ./config.sh remove --token "$REMOVE_TOKEN" ||
            error "Échec de la suppression du runner sur GitHub."

    else

        gh api --method DELETE \
            "repos/${GITHUB_USER}/${GITHUB_REPO}/actions/runners/${RUNNER_ID}" ||
            error "Impossible de supprimer le runner sur GitHub."

    fi

    unset REMOVE_TOKEN

    log "Enregistrement GitHub supprimé."

fi

# ==================================================
# 10. SUPPRESSION DES FICHIERS LOCAUX
# ==================================================

log "Suppression du dossier local"

if [[ -d "$RUNNER_DIR" ]]; then
    rm -rf -- "$RUNNER_DIR"
    log "Dossier runner supprimé."
fi

if [[ -d "$TEMP_DIR" ]]; then
    rm -rf -- "$TEMP_DIR"
    log "Dossier temporaire supprimé."
fi

# ==================================================
# 11. VERIFICATION FINALE
# ==================================================

log "Vérification finale"

[[ ! -e "$RUNNER_DIR" ]] ||
    error "Le dossier du runner existe toujours."

if [[ -n "$RUNNER_ID" ]]; then
    REMAINING_RUNNER=$(gh api --paginate \
        "repos/${GITHUB_USER}/${GITHUB_REPO}/actions/runners" \
        --jq ".runners[] | select(.name == \"${RUNNER_NAME}\") | .name")

    [[ -z "$REMAINING_RUNNER" ]] ||
        error "Le runner existe encore sur GitHub."
fi

echo
echo "=========================================="
echo "     SUPPRESSION TERMINEE AVEC SUCCES"
echo "=========================================="
echo "Compte GitHub : $GITHUB_ACCOUNT"
echo "Dépôt         : $REPO_URL"
echo "Runner        : $RUNNER_NAME"
echo "Dossier       : supprimé"
echo "Service       : désinstallé si présent"
echo "GitHub        : vérifié"
echo "Archives      : conservées"
echo "Références    : conservées"
echo "=========================================="