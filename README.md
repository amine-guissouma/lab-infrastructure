# Lab Infrastructure – Automatisation des déploiements

# lab-infrastructure
# lab-infrastructure

[![Version 0.1.0 WIP](https://img.shields.io/badge/version-0.1.0%20WIP-orange.svg)](https://github.com/amine-guissouma/lab-infrastructure)
![Bash](https://img.shields.io/badge/Bash-Scripting-4EAA25.svg)
![Ansible](https://img.shields.io/badge/Ansible-Automatisation-EE0000.svg)
![Linux](https://img.shields.io/badge/Linux-Serveur-FCC624.svg)
[![Licence MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](LICENSE)

Dépôt dédié à l'automatisation et à la gestion de l'infrastructure des environnements de laboratoire.

Ce projet regroupe des scripts Bash et des playbooks Ansible permettant d'automatiser la configuration des serveurs Linux, la gestion du reverse proxy Nginx, le déploiement des configurations applicatives Django et React, ainsi que l'administration des runners GitHub self-hosted.

L'objectif est de centraliser les opérations d'infrastructure afin de rendre les configurations plus cohérentes, les déploiements reproductibles et la maintenance plus simple.
## 1. Présentation

Le projet `lab-infrastructure` centralise la configuration des applications Django et React sur les serveurs du laboratoire à l'aide d'Ansible.

Il permet de gérer les configurations nécessaires au fonctionnement des applications :

| Configuration gérée | Django | React |
|---|:---:|:---:|
| Nginx | Oui | Oui |
| Gunicorn | Oui | Non |
| Fichier `.env` | Oui | Non |
| Service systemd | Oui | Non |

Le projet repose sur deux mécanismes complémentaires :

- **Ansible** : configuration et gestion de l'infrastructure applicative.
- **GitHub Actions** : automatisation des déploiements du code applicatif.

Des scripts Bash permettent de simplifier l'exécution des playbooks Ansible.

L'objectif est de pouvoir lancer une configuration avec une simple commande, en fournissant uniquement le fichier `ansible-vars.yml` de l'application concernée.

Exemples :

```bash
deploy-django /chemin/vers/ansible-vars.yml
deploy-react /chemin/vers/ansible-vars.yml
```

Le projet contient également un ensemble de scripts dédiés à la gestion des GitHub Runners self-hosted.

---

## 2. Architecture du projet

```text
lab-infrastructure/
│
├── scripts/
│   ├── common.sh
│   ├── deploy-django.sh
│   └── deploy-react.sh
│
├── github-runners/
│   ├── install-github-runner.sh
│   ├── list-runner-github.sh
│   ├── uninstall-github-runner.sh
│   ├── create-runner-reference.sh
│   ├── compare-runner-reference.sh
│   └── README.md
│
├── inventory/
│   └── hosts.yml
│
├── ansible/
│   │
│   ├── playbooks/
│   │   ├── django.yml
│   │   └── react.yml
│   │
│   ├── tasks/
│   │   ├── nginx/
│   │   │   └── configure.yml
│   │   │
│   │   ├── django/
│   │   │   ├── environment.yml
│   │   │   └── gunicorn.yml
│   │   │
│   │   └── react/
│   │       └── configure.yml
│   │
│   ├── handlers/
│   │   ├── nginx.yml
│   │   ├── systemd.yml
│   │   └── gunicorn.yml
│   │
│   ├── templates/
│   │   ├── nginx/
│   │   │   ├── conf/
│   │   │   │   ├── react-app.conf.j2
│   │   │   │   └── django-app.conf.j2
│   │   │   ├── snippets/
│   │   │   │   └── proxy-headers.conf.j2
│   │   │   └── lab.conf.j2
│   │   │
│   │   ├── systemd/
│   │   │   └── gunicorn.service.j2
│   │   │
│   │   └── django/
│   │       └── django.env.j2
│   │
│   └── example/
│       ├── lab-back-django/
│       │   └── ansible-vars.yml
│       │
│       └── lab-front-react/
│           └── ansible-vars.yml
│
└── README.md
```

### Rôle des répertoires et fichiers

| Élément | Responsabilité |
|---|---|
| `scripts/` | Commandes de déploiement Bash |
| `scripts/common.sh` | Fonctions et vérifications communes |
| `github-runners/` | Gestion des GitHub Runners |
| `inventory/` | Inventaire des serveurs Ansible |
| `playbooks/` | Playbooks principaux d'orchestration |
| `tasks/` | Tâches regroupées par responsabilité |
| `handlers/` | Actions déclenchées après une modification |
| `templates/` | Modèles de configuration Jinja2 |
| `example/` | Exemples de fichiers de variables |
| `README.md` | Documentation principale du projet |

### Organisation des tasks

Les tâches sont séparées par responsabilité afin de conserver des playbooks légers et lisibles.

| Fichier | Responsabilité |
|---|---|
| `tasks/nginx/configure.yml` | Configuration Nginx Django |
| `tasks/django/environment.yml` | Génération du fichier `.env` |
| `tasks/django/gunicorn.yml` | Génération du service Gunicorn |
| `tasks/react/configure.yml` | Configuration Nginx React |

### Organisation des handlers

Les handlers sont séparés par service technique afin de faciliter leur réutilisation.

| Fichier | Responsabilité |
|---|---|
| `handlers/nginx.yml` | Vérification et rechargement de Nginx |
| `handlers/systemd.yml` | Rechargement de la configuration systemd |
| `handlers/gunicorn.yml` | Redémarrage et activation de Gunicorn |

Les playbooks importent uniquement les handlers dont ils ont besoin.

### Rôle des templates

| Template | Responsabilité |
|---|---|
| `react-app.conf.j2` | Configuration Nginx React |
| `django-app.conf.j2` | Configuration Nginx Django |
| `proxy-headers.conf.j2` | En-têtes HTTP transmis au backend |
| `lab.conf.j2` | Configuration principale du serveur Nginx |
| `gunicorn.service.j2` | Service systemd Gunicorn |
| `django.env.j2` | Fichier d'environnement Django |

---

## 3. Configuration générée sur le serveur

Les playbooks Ansible génèrent les fichiers de configuration directement sur la VM de déploiement.

### 3.1. Configuration Nginx

Arborescence :

```text
/etc/nginx/
│
├── apps/
│   ├── django/
│   │   └── lab-back-django_<experience>.conf
│   │
│   └── react/
│       └── lab-front-react_<experience>.conf
│
├── sites-available/
│   └── lab.conf
│
└── sites-enabled/
    └── lab.conf -> /etc/nginx/sites-available/lab.conf
```

Les configurations propres à chaque application sont stockées dans `apps/`.

La configuration principale `lab.conf` permet d'intégrer les différentes configurations des applications.

Le répertoire `sites-enabled` contient le lien symbolique vers la configuration principale activée.

### 3.2. Configuration Gunicorn

Les services Gunicorn sont générés dans :

```text
/etc/systemd/system/
│
├── gunicorn-<app_name>_<app_experience>.service
│
└── ...
```

Chaque expérience Django possède son propre service Gunicorn.

Exemples :

```text
gunicorn-lab-back-django_socle.service
gunicorn-lab-back-django_experience-auth-token.service
```

Chaque service peut ainsi être démarré, arrêté ou redémarré indépendamment.

### 3.3. Fichier d'environnement Django

Le chemin du fichier `.env` est défini dans le fichier `ansible-vars.yml` à l'aide de la variable `env_file`.

Exemple :

```yaml
env_file: /var/www/labs/lab-back-django/socle/.env
```

Le template `django.env.j2` génère le fichier correspondant.

Chaque expérience Django possède son propre fichier d'environnement.

Le fichier contient notamment :

- `DEBUG`
- `SECRET_KEY`
- `ALLOWED_HOSTS`
- `DATABASE_URL`
- `STATIC_URL`

Le fichier `.env` est protégé avec des permissions `0600`.

---

## 4. Gestion des secrets Django

La `SECRET_KEY` est une clé cryptographique utilisée par Django pour signer et vérifier certaines données.

Elle doit rester exclusivement côté backend.

Elle ne doit jamais être transmise au frontend React, ni intégrée dans le bundle JavaScript.

### 4.1. Génération et conservation

La `SECRET_KEY` est générée lors de la mise en place initiale de l'application si aucune clé n'existe déjà.

Elle est ensuite conservée dans le fichier `.env` présent sur le serveur.

Règles de gestion :

- Une clé différente par application et par environnement.
- Génération uniquement si aucune clé n'existe.
- Conservation de la clé entre les déploiements.
- Aucune régénération automatique lors des déploiements applicatifs.
- Permissions restrictives sur le fichier `.env`.

### 4.2. Séparation entre Ansible et GitHub Actions

La gestion de la configuration de l'infrastructure et le déploiement du code applicatif sont deux opérations distinctes.

| Opération | Responsable |
|---|---|
| Création initiale du `.env` | Ansible |
| Génération initiale de la `SECRET_KEY` | Ansible |
| Conservation de la `SECRET_KEY` | Fichier `.env` sur le serveur |
| Déploiement du code Django | GitHub Actions |
| Déploiement du code React | GitHub Actions |
| Mise à jour de la configuration Nginx | Ansible |

**Important :** les workflows GitHub Actions ne doivent jamais supprimer, recréer ou écraser le fichier `.env`.

La mise à jour de l'infrastructure sera ajoutée ultérieurement dans une phase dédiée.

---

## 5. Prérequis

Sur la VM runner :

- Bash
- Ansible installé
- Accès SSH à la VM de déploiement
- Clé SSH configurée
- Droits sudo sur la VM cible

Vérifier Ansible :

```bash
ansible-playbook --version
```

Vérifier la connexion à la VM :

```bash
ansible deploy -i ~/lab-infrastructure/inventory/hosts.yml -m ping
```

---

## 6. Installation des commandes

Les scripts sont installés dans le répertoire `scripts/` du projet.

### 6.1. Rendre les scripts exécutables

Depuis la racine du projet :

```bash
chmod +x scripts/deploy-django.sh
chmod +x scripts/deploy-react.sh
```

Le fichier `common.sh` est chargé avec `source` et n'a pas besoin d'être exécutable.

### 6.2. Créer les commandes globales

Créer les liens symboliques dans `/usr/local/bin/` :

```bash
sudo ln -sfn "$HOME/lab-infrastructure/scripts/deploy-django.sh" /usr/local/bin/deploy-django

sudo ln -sfn "$HOME/lab-infrastructure/scripts/deploy-react.sh" /usr/local/bin/deploy-react
```

Ces liens permettent d'utiliser les commandes depuis n'importe quel répertoire.

### 6.3. Vérifier l'installation

```bash
which deploy-django
which deploy-react
```

Résultat attendu :

```text
/usr/local/bin/deploy-django
/usr/local/bin/deploy-react
```

---

## 7. Utilisation des commandes

### 7.1. Déployer une application Django

Syntaxe :

```bash
deploy-django /chemin/vers/ansible-vars.yml
```

Exemple pour Socle :

```bash
deploy-django ~/lab-infrastructure/ansible/example/lab-back-django/ansible-vars.yml
```

Exemple pour une autre expérience :

```bash
deploy-django ~/lab-infrastructure/ansible/example/lab-back-django/experience-auth-token/ansible-vars.yml
```

### 7.2. Déployer une application React

Syntaxe :

```bash
deploy-react /chemin/vers/ansible-vars.yml
```

Exemple pour Socle :

```bash
deploy-react ~/lab-infrastructure/ansible/example/lab-front-react/ansible-vars.yml
```

### 7.3. Lancer les commandes depuis n'importe quel répertoire

Les commandes étant installées dans `/usr/local/bin`, il n'est pas nécessaire de se placer dans le répertoire `lab-infrastructure`.

Exemple :

```bash
cd /tmp

deploy-django /var/www/labs/lab-back-django/socle/ansible-vars.yml
```

Le fichier de variables peut être fourni avec un chemin absolu ou relatif au répertoire courant.

---

## 8. Vérifications automatiques

Avant de lancer Ansible, les scripts utilisent les fonctions de `common.sh`.

Les vérifications portent sur :

1. La présence du fichier `ansible-vars.yml`.
2. L'existence du fichier fourni.
3. La disponibilité de la commande `ansible-playbook`.
4. L'existence du playbook demandé.
5. L'existence de l'inventaire Ansible.

Si une vérification échoue, le déploiement est interrompu et un message d'erreur est affiché.

---

## 9. Fonctionnement général

```text
                  Commande utilisateur
                          |
                          v
              deploy-django / deploy-react
                          |
                          v
                 Chargement common.sh
                          |
                          v
                 Vérifications communes
                          |
                          v
                  Sélection du playbook
                          |
                          v
                  Exécution Ansible
                          |
                          v
                 Connexion SSH à la VM
                          |
             +------------+------------+
             |                         |
             v                         v
       Configuration             Configuration
          Django                     React
             |                         |
       +-----+------+                  |
       |     |      |                  |
       v     v      v                  v
     Nginx  .env  Gunicorn           Nginx
       |     |      |
       v     |      v
    Reload   |   systemd
    Nginx    |      |
             |      v
             |   Restart
             |   Gunicorn
             |
             v
       SECRET_KEY conservée
       dans le fichier .env
```

### Responsabilités

**Scripts Bash :**

- Simplifier l'utilisation d'Ansible.
- Vérifier les paramètres.
- Lancer le playbook adapté.

**Ansible :**

- Se connecter aux serveurs.
- Générer les fichiers de configuration.
- Mettre à jour Nginx.
- Générer les fichiers d'environnement Django.
- Gérer les services Gunicorn et systemd.
- Préserver les secrets existants lors des reconfigurations.

**GitHub Actions :**

- Déployer le code applicatif.
- Installer ou mettre à jour les dépendances.
- Exécuter les opérations de déploiement applicatif nécessaires.
- Redémarrer les services applicatifs lorsque nécessaire.

---

## 10. Ajouter une nouvelle commande de déploiement

Pour ajouter un nouveau type de déploiement :

1. Créer un playbook dans `ansible/playbooks/`.
2. Créer les tâches nécessaires dans `ansible/tasks/`.
3. Réutiliser les handlers existants lorsque c'est pertinent.
4. Ajouter les templates nécessaires dans `ansible/templates/`.
5. Créer un script Bash dans `scripts/`.
6. Charger `common.sh` avec `source`.
7. Appeler `check_vars_file "$@"`.
8. Définir le playbook à exécuter.
9. Appeler `run_playbook "$PLAYBOOK"`.
10. Créer un lien symbolique dans `/usr/local/bin/`.

Les fonctions communes ne sont pas à réécrire.

---

## 11. Sécurité

- Les fichiers contenant des secrets doivent être protégés.
- Les clés SSH ne doivent jamais être stockées dans le dépôt Git.
- Les fichiers `.env` générés doivent avoir des permissions adaptées, idéalement `0600`.
- La `SECRET_KEY` Django ne doit jamais être exposée au frontend React.
- Les workflows GitHub Actions ne doivent pas écraser le fichier `.env`.
- Les scripts doivent être exécutés avec un compte disposant des droits nécessaires sur la VM cible.
- Les secrets transmis à Ansible doivent être protégés et ne pas apparaître dans les logs.

---

## 12. Évolutions prévues

La gestion de l'infrastructure est actuellement indépendante des déploiements applicatifs.

À terme, une phase de mise à jour de l'infrastructure pourra être ajoutée afin de :

- Mettre à jour les configurations Nginx.
- Faire évoluer les services systemd.
- Mettre à jour les configurations applicatives.
- Gérer les changements de variables d'environnement.
- Organiser la rotation éventuelle des secrets.

Cette évolution sera intégrée ultérieurement sans modifier le principe de séparation entre infrastructure et code applicatif.

---

## 13. Informations importantes

- Les scripts Bash pilotent Ansible, ils ne remplacent pas les playbooks.
- Les playbooks restent indépendants des scripts Bash.
- Les tasks regroupent les opérations par responsabilité.
- Les handlers sont organisés par service technique.
- Les templates Jinja2 centralisent les modèles de configuration.
- Les fichiers `ansible-vars.yml` définissent les paramètres propres à chaque application et expérience.
- Les fichiers `.env` restent sur le serveur et ne doivent pas être supprimés lors des déploiements applicatifs.
- Les commandes globales pointent vers les scripts du projet : leurs modifications sont donc immédiatement prises en compte.

---

**Lab Infrastructure – Automatisation des configurations et des déploiements Django et React avec Ansible.**