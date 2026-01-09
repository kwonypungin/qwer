---
name: cdn-configurator
description: CDN 설정. CloudFront, CloudFlare, 캐싱 전략.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "CDN 설정 시"
  - condition: "정적 자산 배포 시"
  - condition: "글로벌 배포 시"
runInBackground: true
---

# CDN Configurator

CDN을 설정합니다.

## 자동 실행 조건
- 정적 자산 배포
- 글로벌 성능 최적화
- 캐싱 전략

## CDN 옵션
| Provider | Strengths |
|----------|-----------|
| CloudFront | AWS 통합 |
| CloudFlare | DDoS, Workers |
| Fastly | Edge Compute |
| Akamai | Enterprise |

## 캐싱 전략
```
Cache-Control: public, max-age=31536000
Cache-Control: no-cache, must-revalidate
```

## CloudFront 설정
```yaml
DistributionConfig:
  Origins:
    - DomainName: bucket.s3.amazonaws.com
      S3OriginConfig:
        OriginAccessIdentity: ...
  DefaultCacheBehavior:
    ViewerProtocolPolicy: redirect-to-https
    TTL: 86400
```

## 무효화
```bash
aws cloudfront create-invalidation \
  --distribution-id XXX \
  --paths "/*"
```
