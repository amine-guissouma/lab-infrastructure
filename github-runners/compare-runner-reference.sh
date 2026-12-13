#!/bin/bash

set -Eeuo pipefail

RUNNER_NAME="${1:?Usage: $0 nom_du_runner}"

BASE_DIR="$HOME/actions-runner"
RUNNER_DIR="$BASE_DIR/runner/$RUNNER_NAME"
REFERENCE_DIR="$BASE_DIR/references/$RUNNER_NAME"

# Vérification du runner
if [[ ! -d "$RUNNER_DIR" ]]; then
    echo "ERREUR : runner introuvable : $RUNNER_DIR"
    exit 1
fi

# Vérification de la référence
if [[ ! -d "$REFERENCE_DIR" ]]; then
    echo "ERREUR : référence introuvable : $REFERENCE_DIR"
    exit 1
fi

if [[ ! -f "$REFERENCE_DIR/checksums.txt" ]]; then
    echo "ERREUR : fichier checksums.txt introuvable."
    exit 1
fi

echo ""
echo "========================================"
echo "       COMPARAISON DU RUNNER"
echo "========================================"
echo ""
echo "Runner     : $RUNNER_NAME"
echo "Référence  : $REFERENCE_DIR"
echo "Actuel     : $RUNNER_DIR"
echo ""

# Dossier temporaire
TMP_DIR=$(mktemp -d)

cleanup() {
    rm -rf -- "$TMP_DIR"
}

trap cleanup EXIT

# Générer les empreintes actuelles
echo "Analyse des fichiers actuels..."

(
    cd "$RUNNER_DIR"

    find . -type f \
        ! -path './_work/*' \
        -print0 |
        sort -z |
        xargs -0 -r sha256sum
) > "$TMP_DIR/current.txt"

# Convertir les anciennes empreintes absolues
# au même format relatif que les nouvelles
sed "s#  $RUNNER_DIR/#  ./#" \
    "$REFERENCE_DIR/checksums.txt" \
    > "$TMP_DIR/reference.txt"

# Comparaison des empreintes
declare -A REF_HASH
declare -A CUR_HASH

while IFS= read -r line; do
    hash="${line:0:64}"
    file="${line:66}"
    REF_HASH["$file"]="$hash"
done < "$TMP_DIR/reference.txt"

while IFS= read -r line; do
    hash="${line:0:64}"
    file="${line:66}"
    CUR_HASH["$file"]="$hash"
done < "$TMP_DIR/current.txt"

# Compteurs
ADDED=0
DELETED=0
MODIFIED=0
IDENTICAL=0

echo ""
echo "========================================"
echo "             DIFFÉRENCES"
echo "========================================"
echo ""

# Fichiers ajoutés et modifiés
for file in "${!CUR_HASH[@]}"; do

    if [[ ! ${REF_HASH[$file]+_} ]]; then

        echo "[AJOUTÉ]   $file"
        ((ADDED+=1))

    elif [[ "${CUR_HASH[$file]}" != "${REF_HASH[$file]}" ]]; then

        echo "[MODIFIÉ]  $file"
        ((MODIFIED+=1))

    else

        ((IDENTICAL+=1))

    fi

done

# Fichiers supprimés
for file in "${!REF_HASH[@]}"; do

    if [[ ! ${CUR_HASH[$file]+_} ]]; then

        echo "[SUPPRIMÉ] $file"
        ((DELETED+=1))

    fi

done

# Résultat
echo ""
echo "========================================"
echo "          RÉSUMÉ DE COMPARAISON"
echo "========================================"
echo ""

echo "Fichiers ajoutés     : $ADDED"
echo "Fichiers supprimés   : $DELETED"
echo "Fichiers modifiés    : $MODIFIED"
echo "Fichiers identiques  : $IDENTICAL"

echo ""
echo "========================================"

if (( ADDED == 0 && DELETED == 0 && MODIFIED == 0 )); then

    echo "RESULTAT : RUNNER IDENTIQUE"
    echo "Aucune différence détectée."

else

    echo "RESULTAT : DIFFERENCES DETECTEES"

fi

echo "========================================"
echo ""