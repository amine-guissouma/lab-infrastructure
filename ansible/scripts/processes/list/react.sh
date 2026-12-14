
---
- name: Lister les applications Django
  hosts: deploy
  become: true
  gather_facts: false

  tasks:
    - name: Exécuter le script de consultation Django
      ansible.builtin.shell: /bin/bash /dev/stdin
      args:
        stdin: "{{ lookup('file', '../scripts/list/django.sh') }}"
      register: django_inventory
      changed_when: false

    - name: Afficher les applications Django
      ansible.builtin.debug:
        msg: "{{ django_inventory.stdout }}"
