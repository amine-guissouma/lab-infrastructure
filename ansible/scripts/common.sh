#!/bin/bash

# Répertoire racine du projet
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

# Inventaire Ansible commun
INVENTORY="$PROJECT_DIR/inventory/hosts.yml"


# Vérifier le fichier de variables fourni en argument
check_vars_file() {

    if [ "$#" -ne 1 ]; then
        echo "Erreur : un fichier ansible-vars.yml doit être fourni."
        echo "Utilisation : deploy-django /chemin/ansible-vars.yml"
        return 1
    fi

    VARS_FILE="$(realpath -e -- "$1")" || {
        echo "Erreur : fichier introuvable : $1"
        return 1
    }

    if [ ! -f "$VARS_FILE" ]; then
        echo "Erreur : le chemin indiqué n'est pas un fichier."
        return 1
    fi
}


# Vérifier la disponibilité d'Ansible
check_ansible() {

    if ! command -v ansible-playbook >/dev/null 2>&1; then
        echo "Erreur : ansible-playbook n'est pas installé ou accessible."
        return 1
    fi
}


# Vérifier l'existence d'un fichier
check_file() {

    if [ ! -f "$1" ]; then
        echo "Erreur : fichier introuvable : $1"
        return 1
    fi
}


# Exécuter un playbook avec les variables fournies
run_playbook() {

    local playbook="$1"

    check_file "$playbook"
    check_file "$INVENTORY"
    check_ansible

    echo "----------------------------------------"
    echo "Lancement du déploiement Ansible"
    echo "Playbook : $playbook"
    echo "Variables : $VARS_FILE"
    echo "----------------------------------------"

    ansible-playbook \
        "$playbook" \
        -i "$INVENTORY" \
        -e "@$VARS_FILE"
}