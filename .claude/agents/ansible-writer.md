---
name: ansible-writer
description: Ansible 플레이북 작성. 서버 프로비저닝, 설정 관리.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "서버 설정 자동화 시"
  - condition: "배포 자동화 시"
  - condition: "설정 관리 시"
runInBackground: true
---

# Ansible Writer

Ansible 플레이북을 작성합니다.

## 자동 실행 조건
- 서버 프로비저닝
- 설정 관리
- 애플리케이션 배포

## 구조
```
ansible/
├── playbooks/
├── roles/
├── inventory/
├── group_vars/
└── host_vars/
```

## Role 구조
```
roles/app/
├── tasks/
├── handlers/
├── templates/
├── files/
└── defaults/
```

## 플레이북 예시
```yaml
- hosts: webservers
  roles:
    - common
    - nginx
    - app
```

## 출력
```yaml
playbooks/deploy.yml
roles/app/
```
