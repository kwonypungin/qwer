---
name: devops-logging
description: "로깅 시스템 구성. ELK Stack, Loki, Fluentd 설정. 로그 수집, 파싱, 시각화. Use for logging setup, log aggregation. Keywords: logging, elk, loki, fluentd, elasticsearch, kibana."
---

# Logging Infrastructure

중앙 집중식 로깅 시스템을 구성하고 로그 분석 환경을 구축합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: log-collector
    trigger: 로그 수집 설정 시
    role: Fluentd/Fluent Bit 설정 생성

  - name: parser-generator
    trigger: 파서 생성 시
    role: 로그 파싱 규칙 및 필터 생성

  - name: query-builder
    trigger: 쿼리 생성 시
    role: Elasticsearch/Loki 쿼리 생성
```

## Loki + Promtail

### Loki 구성

```yaml
# loki/loki-config.yaml
auth_enabled: false

server:
  http_listen_port: 3100
  grpc_listen_port: 9096

common:
  instance_addr: 127.0.0.1
  path_prefix: /loki
  storage:
    filesystem:
      chunks_directory: /loki/chunks
      rules_directory: /loki/rules
  replication_factor: 1
  ring:
    kvstore:
      store: inmemory

query_range:
  results_cache:
    cache:
      embedded_cache:
        enabled: true
        max_size_mb: 100

schema_config:
  configs:
    - from: 2020-10-24
      store: boltdb-shipper
      object_store: filesystem
      schema: v11
      index:
        prefix: index_
        period: 24h

ruler:
  alertmanager_url: http://alertmanager:9093

limits_config:
  retention_period: 744h  # 31 days
  enforce_metric_name: false
  reject_old_samples: true
  reject_old_samples_max_age: 168h
  ingestion_rate_mb: 4
  ingestion_burst_size_mb: 6
  max_streams_per_user: 10000
  max_line_size: 256kb
```

### Promtail 구성

```yaml
# loki/promtail-config.yaml
server:
  http_listen_port: 9080
  grpc_listen_port: 0

positions:
  filename: /tmp/positions.yaml

clients:
  - url: http://loki:3100/loki/api/v1/push
    tenant_id: default

scrape_configs:
  # Kubernetes Pods
  - job_name: kubernetes-pods
    kubernetes_sd_configs:
      - role: pod
    pipeline_stages:
      - cri: {}
      - multiline:
          firstline: '^\d{4}-\d{2}-\d{2}'
          max_wait_time: 3s
      - json:
          expressions:
            level: level
            message: msg
            timestamp: time
      - labels:
          level:
      - timestamp:
          source: timestamp
          format: RFC3339Nano
    relabel_configs:
      - source_labels:
          - __meta_kubernetes_pod_controller_name
        regex: ([0-9a-z-.]+?)(-[0-9a-f]{8,10})?
        action: replace
        target_label: __tmp_controller_name
      - source_labels:
          - __meta_kubernetes_pod_label_app_kubernetes_io_name
          - __meta_kubernetes_pod_label_app
          - __tmp_controller_name
          - __meta_kubernetes_pod_name
        regex: ^;*([^;]+)(;.*)?$
        action: replace
        target_label: app
      - source_labels:
          - __meta_kubernetes_pod_annotation_kubernetes_io_name
          - __meta_kubernetes_pod_label_component
        regex: ^;*([^;]+)(;.*)?$
        action: replace
        target_label: component
      - action: replace
        source_labels:
          - __meta_kubernetes_pod_node_name
        target_label: node_name
      - action: replace
        source_labels:
          - __meta_kubernetes_namespace
        target_label: namespace
      - action: replace
        source_labels:
          - __meta_kubernetes_pod_name
        target_label: pod
      - action: replace
        source_labels:
          - __meta_kubernetes_pod_container_name
        target_label: container
      - action: labelmap
        regex: __meta_kubernetes_pod_label_(.+)
      - replacement: /var/log/pods/*$1/*.log
        separator: /
        source_labels:
          - __meta_kubernetes_pod_uid
          - __meta_kubernetes_pod_container_name
        target_label: __path__

  # System logs
  - job_name: system
    static_configs:
      - targets:
          - localhost
        labels:
          job: system
          __path__: /var/log/*.log
```

## ELK Stack

### Elasticsearch

```yaml
# elk/elasticsearch.yml
cluster.name: "logging-cluster"
network.host: 0.0.0.0

discovery.type: single-node

xpack.security.enabled: true
xpack.security.enrollment.enabled: true

xpack.security.http.ssl:
  enabled: true
  keystore.path: certs/http.p12

xpack.security.transport.ssl:
  enabled: true
  verification_mode: certificate
  keystore.path: certs/transport.p12
  truststore.path: certs/transport.p12

indices.lifecycle.poll_interval: 1m

# Index Lifecycle Management
xpack.ilm.enabled: true
```

### Logstash Pipeline

```ruby
# elk/logstash/pipeline/main.conf
input {
  beats {
    port => 5044
    ssl => true
    ssl_certificate => "/etc/logstash/certs/logstash.crt"
    ssl_key => "/etc/logstash/certs/logstash.key"
  }

  kafka {
    bootstrap_servers => "kafka:9092"
    topics => ["logs"]
    codec => json
    consumer_threads => 4
  }
}

filter {
  # JSON 파싱
  if [message] =~ /^\{/ {
    json {
      source => "message"
      target => "parsed"
    }

    mutate {
      rename => { "[parsed][level]" => "level" }
      rename => { "[parsed][msg]" => "log_message" }
      rename => { "[parsed][time]" => "log_time" }
    }
  }

  # 타임스탬프 파싱
  date {
    match => [ "log_time", "ISO8601", "yyyy-MM-dd HH:mm:ss" ]
    target => "@timestamp"
  }

  # Grok 패턴 (Nginx 액세스 로그)
  if [type] == "nginx" {
    grok {
      match => { "message" => "%{COMBINEDAPACHELOG}" }
    }

    geoip {
      source => "clientip"
    }

    useragent {
      source => "agent"
      target => "user_agent"
    }
  }

  # 애플리케이션 로그 파싱
  if [type] == "application" {
    grok {
      match => {
        "message" => [
          "%{TIMESTAMP_ISO8601:timestamp} %{LOGLEVEL:level} %{GREEDYDATA:log_message}",
          "%{GREEDYDATA:log_message}"
        ]
      }
    }
  }

  # 에러 스택트레이스 멀티라인
  multiline {
    pattern => "^%{TIMESTAMP_ISO8601}"
    negate => true
    what => "previous"
  }

  # 필드 정리
  mutate {
    remove_field => [ "host", "agent", "ecs", "input", "log" ]
    add_field => { "environment" => "%{[kubernetes][namespace]}" }
  }

  # 민감 정보 마스킹
  mutate {
    gsub => [
      "message", "password=[^&\s]+", "password=***",
      "message", "token=[^&\s]+", "token=***",
      "message", "api_key=[^&\s]+", "api_key=***"
    ]
  }
}

output {
  elasticsearch {
    hosts => ["elasticsearch:9200"]
    user => "elastic"
    password => "${ELASTIC_PASSWORD}"
    index => "logs-%{[environment]}-%{+YYYY.MM.dd}"
    ilm_enabled => true
    ilm_rollover_alias => "logs"
    ilm_pattern => "000001"
    ilm_policy => "logs-policy"
  }

  # 에러 로그 별도 전송
  if [level] == "error" or [level] == "ERROR" {
    slack {
      url => "${SLACK_WEBHOOK_URL}"
      format => "Error in %{[kubernetes][pod]}: %{message}"
    }
  }
}
```

### Index Lifecycle Policy

```json
{
  "policy": {
    "phases": {
      "hot": {
        "min_age": "0ms",
        "actions": {
          "rollover": {
            "max_primary_shard_size": "50gb",
            "max_age": "1d"
          },
          "set_priority": {
            "priority": 100
          }
        }
      },
      "warm": {
        "min_age": "7d",
        "actions": {
          "shrink": {
            "number_of_shards": 1
          },
          "forcemerge": {
            "max_num_segments": 1
          },
          "set_priority": {
            "priority": 50
          }
        }
      },
      "cold": {
        "min_age": "30d",
        "actions": {
          "set_priority": {
            "priority": 0
          }
        }
      },
      "delete": {
        "min_age": "90d",
        "actions": {
          "delete": {}
        }
      }
    }
  }
}
```

## Fluent Bit

```yaml
# fluentbit/fluent-bit.conf
[SERVICE]
    Flush         5
    Daemon        Off
    Log_Level     info
    Parsers_File  parsers.conf
    HTTP_Server   On
    HTTP_Listen   0.0.0.0
    HTTP_Port     2020

[INPUT]
    Name              tail
    Tag               kube.*
    Path              /var/log/containers/*.log
    Parser            cri
    DB                /var/log/flb_kube.db
    Mem_Buf_Limit     50MB
    Skip_Long_Lines   On
    Refresh_Interval  10

[FILTER]
    Name                kubernetes
    Match               kube.*
    Kube_URL            https://kubernetes.default.svc:443
    Kube_CA_File        /var/run/secrets/kubernetes.io/serviceaccount/ca.crt
    Kube_Token_File     /var/run/secrets/kubernetes.io/serviceaccount/token
    Kube_Tag_Prefix     kube.var.log.containers.
    Merge_Log           On
    Merge_Log_Key       log_processed
    K8S-Logging.Parser  On
    K8S-Logging.Exclude On

[FILTER]
    Name          modify
    Match         *
    Add           cluster ${CLUSTER_NAME}
    Add           environment ${ENVIRONMENT}

[OUTPUT]
    Name            loki
    Match           *
    Host            loki
    Port            3100
    Labels          job=fluent-bit
    Label_keys      $kubernetes['namespace_name'],$kubernetes['pod_name']
    Remove_keys     kubernetes,stream

[OUTPUT]
    Name            es
    Match           *
    Host            elasticsearch
    Port            9200
    Index           logs
    Type            _doc
    HTTP_User       elastic
    HTTP_Passwd     ${ELASTIC_PASSWORD}
    Logstash_Format On
    Logstash_Prefix logs
    Retry_Limit     False
```

## 출력 형식

```
📝 로깅 시스템 구성 완료

스택: Loki + Promtail (또는 ELK)

생성된 파일:
- loki/loki-config.yaml
- loki/promtail-config.yaml
- elk/elasticsearch.yml
- elk/logstash/pipeline/*.conf
- fluentbit/fluent-bit.conf

로그 수집:
- Kubernetes Pod 로그
- 시스템 로그 (/var/log)
- 애플리케이션 로그

파싱 규칙:
- JSON 자동 파싱
- Nginx 액세스 로그
- 멀티라인 스택트레이스

보존 정책:
- Hot: 7일 (고성능)
- Warm: 30일 (압축)
- Cold: 90일 (아카이브)
- Delete: 90일 이후

다음 단계:
1. Loki/Elasticsearch 배포
2. Promtail/Fluent Bit 배포
3. Grafana 데이터소스 연결
```

## 훅 연동

```json
{
  "hooks": {
    "PostToolCall": [
      {
        "matcher": "Write:**/logstash/**/*.conf",
        "command": "logstash --config.test_and_exit -f $(cat) || true"
      }
    ]
  }
}
```

## 관련 명령어

- `/devops-monitoring` - 모니터링 구성
- `/devops-tracing` - 분산 트레이싱
- `/devops-alerting` - 알림 설정
