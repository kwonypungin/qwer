---
name: mcp-canva
description: "Canva MCP 통합. 디자인 생성, 템플릿 작업, 이미지 편집, 브랜드 에셋 관리. Use for design creation, template usage, image editing. Keywords: canva, design, template, image, brand, graphics, editing."
autoTrigger:
  - condition: "디자인 생성 필요 시"
  - condition: "이미지 편집 시"
  - condition: "템플릿 작업 시"
---

# Canva MCP Integration

Canva MCP를 통해 디자인을 생성합니다.

## 자동 실행 조건

- 그래픽 디자인 필요
- 템플릿 기반 작업
- 브랜드 에셋 생성

## 기능

### 디자인
```
create_design: 새 디자인 생성
get_design: 디자인 조회
update_design: 디자인 수정
export_design: 디자인 내보내기
```

### 템플릿
```
list_templates: 템플릿 목록
use_template: 템플릿 사용
```

### 에셋
```
upload_asset: 에셋 업로드
list_assets: 에셋 목록
```

## 사용 예시

```
"프로젝트 로고 디자인 만들어줘"
→ Canva MCP로 디자인 생성
→ 템플릿 선택 및 커스터마이징
```

## 디자인 유형

- 로고
- 소셜 미디어 포스트
- 프레젠테이션
- 배너
- 인포그래픽
