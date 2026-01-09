---
name: mcp-youtube
description: "YouTube MCP 통합. 영상 정보 조회, 자막 추출, 채널 분석, 플레이리스트 관리. Use for video information, transcript extraction, channel analysis. Keywords: youtube, video, transcript, channel, playlist, caption."
autoTrigger:
  - condition: "YouTube 영상 분석 시"
  - condition: "자막 추출 필요 시"
  - condition: "영상 정보 조회 시"
---

# YouTube MCP Integration

YouTube MCP를 통해 영상 정보를 분석합니다.

## 자동 실행 조건

- YouTube 영상 내용 분석
- 자막/트랜스크립트 추출
- 채널 정보 조회

## 기능

### 영상 정보
```
get_video_info: 영상 메타데이터
get_transcript: 자막 추출
get_comments: 댓글 조회
```

### 채널
```
get_channel_info: 채널 정보
list_videos: 영상 목록
```

### 플레이리스트
```
get_playlist: 플레이리스트 조회
```

## 사용 예시

```
"이 YouTube 영상 요약해줘"
→ YouTube MCP로 자막 추출
→ 내용 요약 생성
```

## 지원 기능

- 자동 생성 자막
- 수동 자막
- 다국어 자막
- 타임스탬프 포함
