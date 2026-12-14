
#!/usr/bin/env bash

set -euo pipefail

SCRIPT_PATH="$(readlink -f "${BASH_SOURCE[0]}")"
PROJECT_ROOT="$(cd "$(dirname "$SCRIPT_PATH")/.." && pwd)"

ansible-playbook \
    -i "$PROJECT_ROOT/inventory/hosts.yml" \
    "$PROJECT_ROOT/ansible/playbooks/list-django.yml"
