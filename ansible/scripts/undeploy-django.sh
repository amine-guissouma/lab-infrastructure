
#!/usr/bin/env bash

set -euo pipefail

SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
PROJECT_ROOT="$(cd "$(dirname "$SCRIPT_PATH")/../.." && pwd)"

PLAYBOOK="$PROJECT_ROOT/ansible/playbooks/undeploy-django.yml"
INVENTORY="$PROJECT_ROOT/inventory/hosts.yml"

if [[ $# -ne 1 ]]; then
    echo "Usage : undeploy-django /chemin/vers/ansible-vars.yml"
    exit 1
fi

VARS_FILE="$(realpath "$1")"

if [[ ! -f "$VARS_FILE" ]]; then
    echo "Erreur : fichier de variables introuvable."
    exit 1
fi

if ! command -v ansible-playbook >/dev/null 2>&1; then
    echo "Erreur : Ansible n'est pas installé."
    exit 1
fi

echo
echo "ATTENTION : cette opération va supprimer :"
echo "- Le service Gunicorn"
echo "- La configuration Nginx Django"
echo "- Le dossier du projet Django"
echo
read -r -p "Confirmer la désinstallation ? (oui/non) : " CONFIRMATION

if [[ "$CONFIRMATION" != "oui" ]]; then
    echo "Désinstallation annulée."
    exit 0
fi

ansible-playbook \
    -i "$INVENTORY" \
    "$PLAYBOOK" \
    --extra-vars "@$VARS_FILE"
