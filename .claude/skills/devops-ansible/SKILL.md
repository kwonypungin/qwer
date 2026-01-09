---
name: devops-ansible
description: "Ansible 자동화 구성. 플레이북 작성, 롤 관리, 인벤토리 설정, 서버 프로비저닝. Use for configuration management. Keywords: ansible, playbook, role, automation, infrastructure."
---

# Ansible Automation

서버 구성 관리와 자동화를 위한 Ansible 플레이북을 작성합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: playbook-writer
    trigger: 플레이북 작성 시
    role: Ansible 플레이북 구조화

  - name: role-generator
    trigger: 롤 생성 시
    role: 재사용 가능한 Ansible 롤 생성

  - name: inventory-manager
    trigger: 인벤토리 관리 시
    role: 동적 인벤토리 구성
```

## 프로젝트 구조

```
ansible/
├── ansible.cfg
├── inventory/
│   ├── production/
│   │   ├── hosts.yml
│   │   └── group_vars/
│   │       ├── all.yml
│   │       └── webservers.yml
│   └── staging/
│       ├── hosts.yml
│       └── group_vars/
├── playbooks/
│   ├── site.yml
│   ├── webservers.yml
│   └── databases.yml
├── roles/
│   ├── common/
│   ├── nginx/
│   ├── nodejs/
│   └── postgresql/
└── group_vars/
    └── all/
        ├── vars.yml
        └── vault.yml
```

## Ansible 설정

```ini
# ansible.cfg
[defaults]
inventory = inventory/production
roles_path = roles
host_key_checking = False
retry_files_enabled = False
stdout_callback = yaml
callback_whitelist = profile_tasks

[privilege_escalation]
become = True
become_method = sudo
become_user = root
become_ask_pass = False

[ssh_connection]
pipelining = True
control_path = /tmp/ansible-%%r@%%h:%%p
```

## 인벤토리

```yaml
# inventory/production/hosts.yml
all:
  children:
    webservers:
      hosts:
        web1:
          ansible_host: 10.0.1.10
        web2:
          ansible_host: 10.0.1.11
      vars:
        nginx_worker_processes: auto
        nginx_worker_connections: 1024

    databases:
      hosts:
        db1:
          ansible_host: 10.0.2.10
          postgresql_role: primary
        db2:
          ansible_host: 10.0.2.11
          postgresql_role: replica

    cache:
      hosts:
        redis1:
          ansible_host: 10.0.3.10

  vars:
    ansible_user: deploy
    ansible_ssh_private_key_file: ~/.ssh/deploy_key
    ansible_python_interpreter: /usr/bin/python3
```

## 메인 플레이북

```yaml
# playbooks/site.yml
---
- name: Apply common configuration
  hosts: all
  roles:
    - common
    - security

- name: Configure web servers
  hosts: webservers
  roles:
    - nginx
    - nodejs
    - app-deploy

- name: Configure database servers
  hosts: databases
  roles:
    - postgresql
    - backup

- name: Configure cache servers
  hosts: cache
  roles:
    - redis
```

## Common 롤

```yaml
# roles/common/tasks/main.yml
---
- name: Update apt cache
  apt:
    update_cache: yes
    cache_valid_time: 3600
  when: ansible_os_family == "Debian"

- name: Install common packages
  package:
    name: "{{ item }}"
    state: present
  loop:
    - curl
    - wget
    - vim
    - htop
    - git
    - unzip

- name: Set timezone
  timezone:
    name: "{{ timezone | default('Asia/Seoul') }}"

- name: Configure NTP
  include_tasks: ntp.yml

- name: Create deploy user
  user:
    name: "{{ deploy_user }}"
    groups: sudo
    shell: /bin/bash
    create_home: yes

- name: Setup SSH keys
  authorized_key:
    user: "{{ deploy_user }}"
    key: "{{ lookup('file', item) }}"
  loop: "{{ ssh_public_keys }}"

- name: Configure firewall
  include_tasks: firewall.yml
  when: configure_firewall | default(true)
```

## Nginx 롤

```yaml
# roles/nginx/tasks/main.yml
---
- name: Install Nginx
  apt:
    name: nginx
    state: present

- name: Create Nginx directories
  file:
    path: "{{ item }}"
    state: directory
    owner: www-data
    group: www-data
    mode: '0755'
  loop:
    - /etc/nginx/sites-available
    - /etc/nginx/sites-enabled
    - /var/log/nginx

- name: Configure Nginx
  template:
    src: nginx.conf.j2
    dest: /etc/nginx/nginx.conf
    validate: 'nginx -t -c %s'
  notify: Reload Nginx

- name: Configure virtual hosts
  template:
    src: vhost.conf.j2
    dest: "/etc/nginx/sites-available/{{ item.name }}"
  loop: "{{ nginx_vhosts }}"
  notify: Reload Nginx

- name: Enable virtual hosts
  file:
    src: "/etc/nginx/sites-available/{{ item.name }}"
    dest: "/etc/nginx/sites-enabled/{{ item.name }}"
    state: link
  loop: "{{ nginx_vhosts }}"
  notify: Reload Nginx

- name: Start Nginx
  service:
    name: nginx
    state: started
    enabled: yes

# roles/nginx/handlers/main.yml
---
- name: Reload Nginx
  service:
    name: nginx
    state: reloaded

- name: Restart Nginx
  service:
    name: nginx
    state: restarted
```

## 앱 배포 롤

```yaml
# roles/app-deploy/tasks/main.yml
---
- name: Create app directory
  file:
    path: "{{ app_path }}"
    state: directory
    owner: "{{ deploy_user }}"
    group: "{{ deploy_user }}"
    mode: '0755'

- name: Clone/update repository
  git:
    repo: "{{ app_repo }}"
    dest: "{{ app_path }}"
    version: "{{ app_version | default('main') }}"
    force: yes
  become_user: "{{ deploy_user }}"
  notify: Restart App

- name: Install dependencies
  npm:
    path: "{{ app_path }}"
    state: present
  become_user: "{{ deploy_user }}"

- name: Build application
  command: npm run build
  args:
    chdir: "{{ app_path }}"
  become_user: "{{ deploy_user }}"
  when: app_build | default(true)

- name: Configure environment
  template:
    src: env.j2
    dest: "{{ app_path }}/.env"
    owner: "{{ deploy_user }}"
    mode: '0600'
  notify: Restart App

- name: Configure systemd service
  template:
    src: app.service.j2
    dest: "/etc/systemd/system/{{ app_name }}.service"
  notify:
    - Reload Systemd
    - Restart App

- name: Start application
  service:
    name: "{{ app_name }}"
    state: started
    enabled: yes

# roles/app-deploy/handlers/main.yml
---
- name: Reload Systemd
  systemd:
    daemon_reload: yes

- name: Restart App
  service:
    name: "{{ app_name }}"
    state: restarted
```

## 실행 스크립트

```bash
#!/bin/bash
# scripts/deploy.sh

ENVIRONMENT=${1:-staging}
PLAYBOOK=${2:-site.yml}
TAGS=${3:-all}

echo "🚀 Deploying to $ENVIRONMENT"

# Vault 암호 파일 확인
if [ ! -f .vault_pass ]; then
  echo "Enter vault password:"
  read -s VAULT_PASS
  echo "$VAULT_PASS" > .vault_pass
  chmod 600 .vault_pass
fi

# 플레이북 실행
ansible-playbook \
  -i "inventory/$ENVIRONMENT" \
  "playbooks/$PLAYBOOK" \
  --vault-password-file .vault_pass \
  --tags "$TAGS" \
  -v

echo "✅ Deployment complete!"
```

## 출력 형식

```
🔧 Ansible 구성 완료

환경: production
호스트: 5대

롤 구조:
├── common (기본 설정)
├── security (보안 강화)
├── nginx (웹 서버)
├── nodejs (앱 런타임)
├── postgresql (데이터베이스)
└── app-deploy (애플리케이션)

인벤토리:
├── webservers: 2대 (web1, web2)
├── databases: 2대 (db1, db2)
└── cache: 1대 (redis1)

플레이북:
- site.yml (전체 배포)
- webservers.yml (웹 서버만)
- databases.yml (DB만)

실행 방법:
./scripts/deploy.sh production site.yml
./scripts/deploy.sh staging webservers.yml app-deploy
```

## 관련 명령어

- `/devops-terraform` - 인프라 프로비저닝
- `/devops-docker` - 컨테이너화
- `/devops-monitoring` - 모니터링 설정
