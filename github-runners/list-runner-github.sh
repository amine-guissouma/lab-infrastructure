
#!/usr/bin/env bash

# Vérifier que GitHub CLI est installé
if ! command -v gh >/dev/null 2>&1; then
    echo "Erreur : GitHub CLI (gh) n'est pas installé."
    exit 1
fi

# Vérifier la connexion GitHub
if ! gh auth status >/dev/null 2>&1; then
    echo "Erreur : aucune connexion GitHub valide."
    exit 1
fi

# Récupérer automatiquement le compte connecté
GITHUB_USER=$(gh api user --jq '.login')

if [[ -z "$GITHUB_USER" ]]; then
    echo "Erreur : impossible de récupérer le compte GitHub."
    exit 1
fi

echo "Compte GitHub : $GITHUB_USER"
echo

# Afficher les runners
printf "%-30s %-30s %-12s %-10s\n" \
    "DEPOT" "RUNNER" "STATUT" "OCCUPE"

# Récupérer les dépôts du compte
gh repo list "$GITHUB_USER" --limit 100 --json name --jq '.[].name' |
while IFS= read -r repo; do

    gh api "repos/$GITHUB_USER/$repo/actions/runners" \
        --jq '.runners[] | [.name, .status, (.busy | tostring)] | @tsv' \
        2>/dev/null |
    while IFS=$'\t' read -r runner statut occupe; do
        printf "%-30s %-30s %-12s %-10s\n" \
            "$repo" "$runner" "$statut" "$occupe"
    done

done