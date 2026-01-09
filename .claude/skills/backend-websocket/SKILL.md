---
name: backend-websocket
description: "WebSocket 실시간 통신. Socket.io, 실시간 이벤트, 룸 관리, 스케일링. Use for real-time communication. Keywords: websocket, socket.io, realtime, events, rooms."
---

# WebSocket Real-time Communication

실시간 양방향 통신을 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: socket-designer
    trigger: 소켓 설계 시
    role: 이벤트 구조 및 프로토콜 설계

  - name: room-manager
    trigger: 룸 관리 시
    role: 채널/룸 기반 통신 구현

  - name: scaling-advisor
    trigger: 스케일링 시
    role: 다중 서버 환경 설정
```

## Socket.io 서버 설정

```typescript
// src/socket/index.ts
import { Server as HttpServer } from 'http';
import { Server, Socket } from 'socket.io';
import { createAdapter } from '@socket.io/redis-adapter';
import { createClient } from 'redis';
import { authenticate } from './middleware/auth';
import { logger } from '../utils/logger';

interface ServerToClientEvents {
  message: (data: { room: string; content: string; userId: string; timestamp: Date }) => void;
  notification: (data: { type: string; message: string }) => void;
  userJoined: (data: { userId: string; room: string }) => void;
  userLeft: (data: { userId: string; room: string }) => void;
  typing: (data: { userId: string; room: string }) => void;
  error: (data: { code: string; message: string }) => void;
}

interface ClientToServerEvents {
  join: (room: string) => void;
  leave: (room: string) => void;
  message: (data: { room: string; content: string }) => void;
  typing: (room: string) => void;
}

interface InterServerEvents {
  ping: () => void;
}

interface SocketData {
  userId: string;
  email: string;
  rooms: Set<string>;
}

export async function createSocketServer(httpServer: HttpServer) {
  const io = new Server<
    ClientToServerEvents,
    ServerToClientEvents,
    InterServerEvents,
    SocketData
  >(httpServer, {
    cors: {
      origin: process.env.CORS_ORIGIN?.split(',') || '*',
      credentials: true,
    },
    pingTimeout: 60000,
    pingInterval: 25000,
  });

  // Redis 어댑터 (스케일링용)
  if (process.env.REDIS_URL) {
    const pubClient = createClient({ url: process.env.REDIS_URL });
    const subClient = pubClient.duplicate();

    await Promise.all([pubClient.connect(), subClient.connect()]);
    io.adapter(createAdapter(pubClient, subClient));

    logger.info('Socket.io Redis adapter configured');
  }

  // 인증 미들웨어
  io.use(authenticate);

  // 연결 핸들러
  io.on('connection', (socket) => {
    logger.info(`Client connected: ${socket.id}`, {
      userId: socket.data.userId,
    });

    socket.data.rooms = new Set();

    // 룸 참여
    socket.on('join', async (room) => {
      if (!isValidRoom(room)) {
        socket.emit('error', { code: 'INVALID_ROOM', message: 'Invalid room' });
        return;
      }

      await socket.join(room);
      socket.data.rooms.add(room);

      socket.to(room).emit('userJoined', {
        userId: socket.data.userId,
        room,
      });

      logger.info(`User ${socket.data.userId} joined room ${room}`);
    });

    // 룸 나가기
    socket.on('leave', async (room) => {
      await socket.leave(room);
      socket.data.rooms.delete(room);

      socket.to(room).emit('userLeft', {
        userId: socket.data.userId,
        room,
      });
    });

    // 메시지 전송
    socket.on('message', async (data) => {
      const { room, content } = data;

      if (!socket.data.rooms.has(room)) {
        socket.emit('error', { code: 'NOT_IN_ROOM', message: 'Not in room' });
        return;
      }

      const message = {
        room,
        content,
        userId: socket.data.userId,
        timestamp: new Date(),
      };

      // 메시지 저장 (옵션)
      await saveMessage(message);

      // 룸의 모든 클라이언트에게 전송
      io.to(room).emit('message', message);
    });

    // 타이핑 표시
    socket.on('typing', (room) => {
      socket.to(room).emit('typing', {
        userId: socket.data.userId,
        room,
      });
    });

    // 연결 해제
    socket.on('disconnect', () => {
      logger.info(`Client disconnected: ${socket.id}`);

      // 모든 룸에 알림
      socket.data.rooms.forEach((room) => {
        socket.to(room).emit('userLeft', {
          userId: socket.data.userId,
          room,
        });
      });
    });

    // 에러 처리
    socket.on('error', (error) => {
      logger.error('Socket error', error);
    });
  });

  return io;
}

function isValidRoom(room: string): boolean {
  return /^[a-zA-Z0-9-_]+$/.test(room);
}

async function saveMessage(message: any): Promise<void> {
  // 메시지 저장 로직
}
```

## 인증 미들웨어

```typescript
// src/socket/middleware/auth.ts
import { Socket } from 'socket.io';
import jwt from 'jsonwebtoken';
import { logger } from '../../utils/logger';

export function authenticate(socket: Socket, next: (err?: Error) => void) {
  const token = socket.handshake.auth.token ||
                socket.handshake.headers.authorization?.split(' ')[1];

  if (!token) {
    return next(new Error('Authentication required'));
  }

  try {
    const payload = jwt.verify(token, process.env.JWT_SECRET!) as {
      userId: string;
      email: string;
    };

    socket.data.userId = payload.userId;
    socket.data.email = payload.email;

    next();
  } catch (error) {
    logger.warn('Socket authentication failed', { error });
    next(new Error('Invalid token'));
  }
}
```

## 클라이언트 SDK

```typescript
// src/socket/client.ts
import { io, Socket } from 'socket.io-client';

interface Message {
  room: string;
  content: string;
  userId: string;
  timestamp: Date;
}

interface Notification {
  type: string;
  message: string;
}

type EventHandler<T> = (data: T) => void;

export class SocketClient {
  private socket: Socket | null = null;
  private handlers: Map<string, Set<EventHandler<any>>> = new Map();

  connect(url: string, token: string): Promise<void> {
    return new Promise((resolve, reject) => {
      this.socket = io(url, {
        auth: { token },
        reconnection: true,
        reconnectionAttempts: 5,
        reconnectionDelay: 1000,
      });

      this.socket.on('connect', () => {
        console.log('Connected to socket server');
        resolve();
      });

      this.socket.on('connect_error', (error) => {
        console.error('Connection error:', error);
        reject(error);
      });

      // 이벤트 라우팅
      this.socket.onAny((event, data) => {
        const handlers = this.handlers.get(event);
        handlers?.forEach((handler) => handler(data));
      });
    });
  }

  disconnect(): void {
    this.socket?.disconnect();
    this.socket = null;
  }

  joinRoom(room: string): void {
    this.socket?.emit('join', room);
  }

  leaveRoom(room: string): void {
    this.socket?.emit('leave', room);
  }

  sendMessage(room: string, content: string): void {
    this.socket?.emit('message', { room, content });
  }

  startTyping(room: string): void {
    this.socket?.emit('typing', room);
  }

  onMessage(handler: EventHandler<Message>): () => void {
    return this.on('message', handler);
  }

  onNotification(handler: EventHandler<Notification>): () => void {
    return this.on('notification', handler);
  }

  onUserJoined(handler: EventHandler<{ userId: string; room: string }>): () => void {
    return this.on('userJoined', handler);
  }

  onUserLeft(handler: EventHandler<{ userId: string; room: string }>): () => void {
    return this.on('userLeft', handler);
  }

  onTyping(handler: EventHandler<{ userId: string; room: string }>): () => void {
    return this.on('typing', handler);
  }

  private on<T>(event: string, handler: EventHandler<T>): () => void {
    if (!this.handlers.has(event)) {
      this.handlers.set(event, new Set());
    }
    this.handlers.get(event)!.add(handler);

    return () => {
      this.handlers.get(event)?.delete(handler);
    };
  }
}

// React Hook
export function useSocket(url: string, token: string) {
  const [client] = useState(() => new SocketClient());
  const [connected, setConnected] = useState(false);

  useEffect(() => {
    client.connect(url, token)
      .then(() => setConnected(true))
      .catch(console.error);

    return () => client.disconnect();
  }, [url, token]);

  return { client, connected };
}
```

## 출력 형식

```
🔌 WebSocket 서버 설정 완료

서버:
├── 엔진: Socket.io
├── 어댑터: Redis (스케일링)
├── 인증: JWT 토큰
└── CORS: 설정됨

이벤트:
클라이언트 → 서버:
├── join (room)
├── leave (room)
├── message (room, content)
└── typing (room)

서버 → 클라이언트:
├── message
├── notification
├── userJoined
├── userLeft
├── typing
└── error

기능:
✅ 룸 기반 통신
✅ 인증/인가
✅ 재연결 처리
✅ 다중 서버 스케일링

클라이언트 SDK:
- TypeScript 타입 지원
- React Hook 제공
- 자동 재연결

모니터링:
- 연결 수
- 메시지 처리량
- 에러율
```

## 관련 명령어

- `/backend-api` - API 개발
- `/backend-queue` - 메시지 큐
- `/devops-k8s` - Kubernetes 배포
