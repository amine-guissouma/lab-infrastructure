#!/usr/bin/env bash

set -euo pipefail

ROOT="/var/www/labs"
NGINX_DIR="/etc/nginx/apps/django"
SYSTEMD_DIR="/etc/systemd/system"

nginx_status=$(systemctl is-active nginx.service 2>/dev/null || true)
nginx_status=${nginx_status:-absent}

printf '\n'
printf '%-35s | %-22s | %-42s | %-42s | %-42s | %-10s\n' \
    "App déployée" \
    "Nginx service" \
    "Nginx config" \
    "Gunicorn service" \
    "Gunicorn config" \
    ".env existe"

printf '%s\n' "$(printf '%0.s-' {1..210})"

count=0

for app_dir in "$ROOT"/*; do
    [[ -d "$app_dir" ]] || continue

    app_name=$(basename "$app_dir")

    for experience_dir in "$app_dir"/*; do
        [[ -d "$experience_dir" ]] || continue

        experience=$(basename "$experience_dir")
        identifier="${app_name}_${experience}"

        nginx_file="$NGINX_DIR/${identifier}.conf"
        gunicorn_name="gunicorn-${identifier}"
        gunicorn_file="$SYSTEMD_DIR/${gunicorn_name}.service"
        env_file="$experience_dir/.env"

        # Vérifier qu'une trace de l'installation existe
        if [[ ! -e "$nginx_file" ]] && \
           [[ ! -e "$gunicorn_file" ]] && \
           [[ ! -f "$env_file" ]]; then
            continue
        fi

        # Configuration Nginx
        if [[ -f "$nginx_file" ]]; then
            nginx_config="django/$(basename "$nginx_file")"
        else
            nginx_config="absent"
        fi

        # Service et configuration Gunicorn
        if [[ -f "$gunicorn_file" ]]; then
            gunicorn_status=$(systemctl is-active "${gunicorn_name}.service" 2>/dev/null || true)
            gunicorn_status=${gunicorn_status:-inconnu}

            gunicorn_service="${gunicorn_name} (${gunicorn_status})"
            gunicorn_config="systemd/$(basename "$gunicorn_file")"
        else
            gunicorn_service="absent"
            gunicorn_config="absent"
        fi

        # Fichier environnement
        if [[ -f "$env_file" ]]; then
            env_status="true"
        else
            env_status="false"
        fi

        printf '%-35s | %-22s | %-42s | %-42s | %-42s | %-10s\n' \
            "${app_name} - ${experience}" \
            "nginx (${nginx_status})" \
            "$nginx_config" \
            "$gunicorn_service" \
            "$gunicorn_config" \
            "$env_status"

        count=$((count + 1))
    done
done

printf '\n%d application(s) Django trouvée(s).\n' "$count"