---
name: responsive-designer
description: 반응형 디자인 구현. 브레이크포인트, 모바일 퍼스트.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "레이아웃 구현 시"
  - condition: "모바일 대응 시"
  - condition: "반응형 UI 필요 시"
runInBackground: true
---

# Responsive Designer

반응형 디자인을 구현합니다.

## 자동 실행 조건
- 레이아웃 구현
- 다중 디바이스 지원
- 모바일 최적화

## 브레이크포인트
| Name | Width |
|------|-------|
| sm | 640px |
| md | 768px |
| lg | 1024px |
| xl | 1280px |
| 2xl | 1536px |

## Mobile First
```css
.container {
  width: 100%;
}

@media (min-width: 768px) {
  .container {
    width: 750px;
  }
}
```

## Tailwind
```html
<div class="w-full md:w-1/2 lg:w-1/3">
```

## 고려사항
- Touch targets (48px)
- Font sizes
- Image optimization
- Viewport meta
