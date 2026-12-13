# Gestion des GitHub Self-Hosted Runners

## 1. Présentation

Ce répertoire regroupe les scripts Bash permettant de gérer les GitHub Self-Hosted Runners installés sur une machine Linux.

L'objectif est de centraliser les opérations liées au cycle de vie des runners :

- Installer un runner sur un dépôt GitHub.
- Lister les runners associés aux dépôts du compte GitHub connecté.
- Désinstaller un runner localement et sur GitHub.
- Créer une référence de configuration d'un runner.
- Comparer un runner avec sa référence afin de détecter les modifications.

Les runners sont installés sous forme de services `systemd` et exécutés avec l'utilisateur système `vmadmin`.

## 2. Arborescence

```text
github-runners/
│
├── install-github-runner.sh
├── list-runner-github.sh
├── uninstall-github-runner.sh
├── create-runner-reference.sh
└── compare-runner-reference.sh
```

## 3. Architecture des runners

Les scripts utilisent l'arborescence suivante :

```text
/home/vmadmin/actions-runner/
│
├── downloaded/
│   └── actions-runner-linux-x64-*.tar.gz
│
├── temps/
│   └── <nom_du_dépôt>/
│
├── runner/
│   ├── lab-back-django/
│   │   ├── config.sh
│   │   ├── run.sh
│   │   ├── svc.sh
│   │   └── ...
│   │
│   └── lab-front-react/
│       ├── config.sh
│       ├── run.sh
│       ├── svc.sh
│       └── ...
│
└── references/
    ├── lab-back-django/
    │   ├── tree.txt
    │   ├── files.txt
    │   ├── sizes.txt
    │   ├── checksums.txt
    │   └── info.txt
    │
    └── lab-front-react/
        ├── tree.txt
        ├── files.txt
        ├── sizes.txt
        ├── checksums.txt
        └── info.txt
```

Chaque runner est associé à un dépôt GitHub.

Le nom du runner est construit automatiquement :

```text
<nom_du_dépôt>-runner-01
```

Exemple :

```text
lab-back-django-runner-01
```

## 4. Prérequis

### Système

- Machine Linux.
- Utilisateur `vmadmin`.
- Accès Internet.
- Droits `sudo` pour installer les dépendances et gérer les services.

### Outils nécessaires

| Outil | Utilisation |
|---|---|
| Bash | Exécution des scripts |
| GitHub CLI (`gh`) | Authentification et appels API GitHub |
| jq | Lecture des réponses JSON |
| tree | Génération de l'arborescence de référence |
| sha256sum | Calcul des empreintes des fichiers |
| systemd | Gestion du service runner |
| tar | Extraction de l'archive du runner |

Les scripts d'installation et de désinstallation utilisent GitHub CLI avec une session authentifiée.

Vérifier l'authentification :

```bash
gh auth status
```

Vérifier le compte connecté :

```bash
gh api user --jq '.login'
```

Le compte connecté doit correspondre au propriétaire du dépôt transmis au script.

Les opérations d'installation et de désinstallation nécessitent des droits administrateur sur le dépôt GitHub.

## 5. Description des scripts

### 5.1 install-github-runner.sh

Ce script automatise l'installation et l'enregistrement d'un runner GitHub.

**Fonctionnement :**

1. Vérification des paramètres.
2. Vérification de l'utilisateur système `vmadmin`.
3. Vérification de GitHub CLI et de l'authentification.
4. Vérification du compte GitHub.
5. Vérification de l'existence du dépôt et des droits administrateur.
6. Vérification qu'un runner portant le même nom n'existe pas déjà.
7. Création des répertoires nécessaires.
8. Téléchargement de l'archive officielle du runner.
9. Extraction des fichiers.
10. Installation des dépendances système.
11. Génération d'un token d'enregistrement.
12. Configuration du runner avec ses labels.
13. Installation et démarrage du service systemd.
14. Vérification du statut `online` sur GitHub.

**Utilisation :**

```bash
./install-github-runner.sh GITHUB_USER GITHUB_REPO
```

Exemple :

```bash
./install-github-runner.sh mon-compte lab-back-django
```

Le runner créé sera :

```text
lab-back-django-runner-01
```

Labels configurés :

```text
self-hosted,linux,x64,lab-back-django
```

### 5.2 list-runner-github.sh

Ce script permet de consulter les runners associés aux dépôts du compte GitHub connecté.

Il récupère automatiquement le compte authentifié avec GitHub CLI.

**Informations affichées :**

- Nom du dépôt.
- Nom du runner.
- Statut du runner.
- Disponibilité du runner pour exécuter un job (`busy`).

**Utilisation :**

```bash
./list-runner-github.sh
```

Aucun paramètre n'est nécessaire.

Le script parcourt les 100 premiers dépôts retournés par GitHub CLI.

### 5.3 uninstall-github-runner.sh

Ce script permet de désinstaller un runner à la fois localement et sur GitHub.

**Fonctionnement :**

1. Vérification des paramètres et de l'utilisateur.
2. Vérification de l'authentification GitHub.
3. Vérification des droits administrateur sur le dépôt.
4. Recherche du runner sur GitHub.
5. Vérification qu'il n'exécute pas de job.
6. Vérification de son installation locale.
7. Demande d'une confirmation manuelle.
8. Génération d'un token de suppression si nécessaire.
9. Arrêt et désinstallation du service systemd.
10. Suppression de l'enregistrement GitHub.
11. Suppression des fichiers locaux du runner.
12. Vérification finale.

**Utilisation :**

```bash
./uninstall-github-runner.sh GITHUB_USER GITHUB_REPO
```

Exemple :

```bash
./uninstall-github-runner.sh mon-compte lab-back-django
```

Une confirmation explicite est demandée :

```text
Pour confirmer, tape exactement : lab-back-django-runner-01

Confirmation :
```

Le script conserve volontairement :

- Les archives dans `downloaded/`.
- Les références dans `references/`.
- Les autres runners installés.

**Attention :** cette opération supprime les fichiers du runner concerné. Vérifier le dépôt et le nom du runner avant de confirmer.

### 5.4 create-runner-reference.sh

Ce script permet de créer une référence initiale d'un runner.

Cette référence sert de point de comparaison pour détecter les changements ultérieurs dans les fichiers du runner.

**Informations enregistrées :**

| Fichier | Contenu |
|---|---|
| `tree.txt` | Arborescence complète du runner |
| `files.txt` | Liste des fichiers |
| `sizes.txt` | Tailles des fichiers et dossiers |
| `checksums.txt` | Empreintes SHA256 des fichiers, hors `_work` |
| `info.txt` | Informations générales sur le runner |

Les informations générales comprennent notamment :

- Nom du runner.
- Date de création de la référence.
- Version du runner.
- Nombre de fichiers.
- Nombre de dossiers.
- Taille totale.

**Utilisation :**

```bash
./create-runner-reference.sh NOM_DU_RUNNER
```

Exemple :

```bash
./create-runner-reference.sh lab-back-django
```

La référence sera créée dans :

```text
/home/vmadmin/actions-runner/references/lab-back-django/
```

Le script refuse d'écraser une référence existante.

### 5.5 compare-runner-reference.sh

Ce script compare les fichiers actuels d'un runner avec les empreintes enregistrées dans sa référence.

Il permet de détecter :

- Les fichiers ajoutés.
- Les fichiers supprimés.
- Les fichiers modifiés.
- Les fichiers identiques.

Le dossier `_work` est exclu de la comparaison.

**Utilisation :**

```bash
./compare-runner-reference.sh NOM_DU_RUNNER
```

Exemple :

```bash
./compare-runner-reference.sh lab-back-django
```

**Exemple de résultat :**

```text
========================================
             DIFFÉRENCES
========================================

[AJOUTÉ]   ./nouveau-fichier
[MODIFIÉ]  ./bin/Runner.Listener
[SUPPRIMÉ] ./ancien-fichier

========================================
          RÉSUMÉ DE COMPARAISON
========================================

Fichiers ajoutés     : 1
Fichiers supprimés   : 1
Fichiers modifiés    : 1
Fichiers identiques  : 120

========================================
RESULTAT : DIFFERENCES DETECTEES
========================================
```

Si aucune différence n'est détectée :

```text
RESULTAT : RUNNER IDENTIQUE
Aucune différence détectée.
```

## 6. Procédure d'utilisation recommandée

Pour installer et suivre un nouveau runner, respecter cet ordre.

### Étape 1 — Vérifier l'authentification GitHub

```bash
gh auth status
```

### Étape 2 — Installer le runner

```bash
./install-github-runner.sh mon-compte lab-back-django
```

### Étape 3 — Vérifier sa présence sur GitHub

```bash
./list-runner-github.sh
```

Le runner doit apparaître avec le statut `online`.

### Étape 4 — Créer sa référence

```bash
./create-runner-reference.sh lab-back-django
```

Cette étape permet de conserver un état de référence de l'installation.

### Étape 5 — Comparer ultérieurement le runner

```bash
./compare-runner-reference.sh lab-back-django
```

Les éventuelles modifications sont affichées.

### Étape 6 — Désinstaller si nécessaire

```bash
./uninstall-github-runner.sh mon-compte lab-back-django
```

## 7. Sécurité

Quelques règles importantes :

- Ne jamais versionner de token GitHub dans le dépôt.
- Utiliser GitHub CLI pour gérer l'authentification.
- Exécuter les scripts avec l'utilisateur `vmadmin`.
- Vérifier les droits administrateur avant toute opération sensible.
- Ne pas supprimer manuellement les fichiers d'un runner sans vérifier son enregistrement sur GitHub.
- Vérifier qu'un runner n'exécute aucun job avant sa désinstallation.
- Conserver les références et les archives pour faciliter les contrôles.

Les tokens générés par les scripts sont temporaires et ne doivent pas être conservés dans les fichiers de configuration.

## 8. Dépannage

### GitHub CLI non authentifiée

```bash
gh auth login
gh auth status
```

### Vérifier les services runners

```bash
systemctl list-units --type=service | grep actions.runner
```

### Consulter le statut d'un service

```bash
sudo systemctl status NOM_DU_SERVICE
```

### Consulter les logs

```bash
sudo journalctl -u NOM_DU_SERVICE -f
```

### Vérifier les runners sur GitHub

```bash
gh api repos/mon-compte/lab-back-django/actions/runners
```

## 9. Évolutions possibles

Les évolutions suivantes pourront être envisagées :

- Gestion de plusieurs runners par dépôt.
- Mise à jour automatisée des runners.
- Vérification périodique de leur disponibilité.
- Comparaison automatique avec les références.
- Centralisation des logs.
- Gestion de plusieurs comptes ou organisations GitHub.

---

**Projet :** `lab-infrastructure`  
**Module :** GitHub Runners  
**Technologie :** Bash / GitHub CLI / systemd  
**Utilisateur système :** `vmadmin`