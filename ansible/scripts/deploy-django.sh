#!/bin/bash

# Arrêter en cas d'erreur
set -e

# Résoudre le chemin réel du script.
# Important pour fonctionner avec un lien symbolique dans /usr/local/bin.
SCRIPT_PATH="$(readlink -f -- "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(dirname "$SCRIPT_PATH")"

# Charger les fonctions communes
source "$SCRIPT_DIR/common.sh"

# Vérifier le fichier de variables
check_vars_file "$@"

# Lancer le déploiement Django
PLAYBOOK="$PROJECT_DIR/ansible/playbooks/django.yml"

run_playbook "$PLAYBOOK"