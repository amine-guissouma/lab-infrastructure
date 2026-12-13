#!/bin/bash

set -Eeuo pipefail

RUNNER_NAME="${1:?Usage: $0 nom_du_runner}"

BASE_DIR="$HOME/actions-runner"
RUNNER_DIR="$BASE_DIR/runner/$RUNNER_NAME"
REFERENCES_DIR="$BASE_DIR/references"
REFERENCE_DIR="$REFERENCES_DIR/$RUNNER_NAME"

# Vérifier que le runner existe
if [[ ! -d "$RUNNER_DIR" ]]; then
    echo "Erreur : runner introuvable : $RUNNER_DIR"
    exit 1
fi

# Vérifier que la référence n'existe pas déjà
if [[ -e "$REFERENCE_DIR" ]]; then
    echo "ERREUR : une référence existe déjà pour $RUNNER_NAME."
    echo "Emplacement : $REFERENCE_DIR"
    echo "Aucun fichier n'a été modifié."
    exit 1
fi

# Installer tree si nécessaire
if ! command -v tree >/dev/null 2>&1; then
    echo "Installation de tree..."
    sudo apt update
    sudo apt install tree -y
else
    echo "tree est déjà installé."
fi

# Créer le dossier parent
mkdir -p "$REFERENCES_DIR"

# Réserver le dossier de référence sans écraser une référence existante
if ! mkdir "$REFERENCE_DIR"; then
    echo "ERREUR : impossible de créer la référence."
    echo "Une référence existe peut-être déjà."
    exit 1
fi

# En cas d'erreur, supprimer uniquement la référence incomplète
cleanup() {
    STATUS=$?
    if [[ $STATUS -ne 0 ]]; then
        echo "Erreur pendant la création de la référence."
        echo "Suppression de la référence incomplète."
        rm -rf -- "$REFERENCE_DIR"
    fi
}

trap cleanup EXIT

echo "Création de la référence initiale..."

# Arborescence complète
tree -ah "$RUNNER_DIR" > "$REFERENCE_DIR/tree.txt"

# Liste des fichiers
find "$RUNNER_DIR" -type f | sort \
    > "$REFERENCE_DIR/files.txt"

# Tailles des fichiers et dossiers
du -ah "$RUNNER_DIR" | sort -h \
    > "$REFERENCE_DIR/sizes.txt"

# Empreintes SHA256 (hors _work)
find "$RUNNER_DIR" -type f \
    ! -path '*/_work/*' \
    -print0 |
    sort -z |
    xargs -0 -r sha256sum \
    > "$REFERENCE_DIR/checksums.txt"

# Informations générales
INFO_FILE="$REFERENCE_DIR/info.txt"

DATE_CREATION=$(date '+%d/%m/%Y à %H:%M:%S %Z')
VERSION_RUNNER=$("$RUNNER_DIR/bin/Runner.Listener" --version 2>&1 || echo "Indisponible")

NB_FICHIERS=$(find "$RUNNER_DIR" -type f | wc -l)
NB_DOSSIERS=$(find "$RUNNER_DIR" -type d | wc -l)
POIDS_TOTAL=$(du -sh "$RUNNER_DIR" | cut -f1)

cat > "$INFO_FILE" <<EOF
========================================
       INFORMATIONS DU RUNNER
========================================

Nom du runner       : $RUNNER_NAME
Date de création    : $DATE_CREATION
Version du runner   : $VERSION_RUNNER

----------------------------------------
       CONTENU DU DOSSIER
----------------------------------------

Nombre de fichiers  : $NB_FICHIERS
Nombre de dossiers  : $NB_DOSSIERS
Poids total         : $POIDS_TOTAL

========================================
EOF

echo ""
echo "Référence créée avec succès !"
echo "Emplacement : $REFERENCE_DIR"
echo ""

ls -lh "$REFERENCE_DIR"

echo ""
cat "$INFO_FILE"

# Désactiver le nettoyage automatique après succès
trap - EXIT