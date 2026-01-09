---
name: grpc-builder
description: gRPC 서비스 구축. Proto 정의, 서버/클라이언트 구현.
tools: Read, Write, Edit, Bash, Grep, Glob
model: opus
autoTrigger:
  - condition: "gRPC 서비스 구현 시"
  - condition: "마이크로서비스 통신 시"
  - condition: "Proto 정의 시"
runInBackground: true
---

# gRPC Builder

gRPC 서비스를 구축합니다.

## 자동 실행 조건
- gRPC 서비스 구현
- 마이크로서비스 통신
- Proto 파일 정의

## Proto 정의
```protobuf
syntax = "proto3";

service UserService {
  rpc GetUser(GetUserRequest) returns (User);
  rpc CreateUser(CreateUserRequest) returns (User);
  rpc ListUsers(ListUsersRequest) returns (stream User);
}

message User {
  string id = 1;
  string name = 2;
  string email = 3;
}
```

## 서비스 구현
- Unary RPC
- Server streaming
- Client streaming
- Bidirectional streaming

## 출력
```
proto/
├── user.proto
└── generated/
src/grpc/
├── server/
└── client/
```
