---
name: frontend-state
description: "프론트엔드 상태 관리. Redux, Zustand, React Query, 전역 상태, 서버 상태. Use for state management. Keywords: redux, zustand, react-query, state, store."
---

# Frontend State Management

효과적인 상태 관리 패턴을 구현합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: store-designer
    trigger: 스토어 설계 시
    role: 상태 구조 및 스토어 설계

  - name: action-generator
    trigger: 액션 생성 시
    role: 상태 변경 액션 정의

  - name: selector-optimizer
    trigger: 셀렉터 최적화 시
    role: 효율적인 데이터 선택 로직
```

## Zustand 스토어

```typescript
// src/stores/auth-store.ts
import { create } from 'zustand';
import { persist, devtools } from 'zustand/middleware';
import { immer } from 'zustand/middleware/immer';

interface User {
  id: string;
  email: string;
  name: string;
  role: 'admin' | 'user';
}

interface AuthState {
  user: User | null;
  token: string | null;
  isAuthenticated: boolean;
  isLoading: boolean;
  error: string | null;
}

interface AuthActions {
  login: (email: string, password: string) => Promise<void>;
  logout: () => void;
  updateUser: (updates: Partial<User>) => void;
  clearError: () => void;
}

type AuthStore = AuthState & AuthActions;

const initialState: AuthState = {
  user: null,
  token: null,
  isAuthenticated: false,
  isLoading: false,
  error: null,
};

export const useAuthStore = create<AuthStore>()(
  devtools(
    persist(
      immer((set, get) => ({
        ...initialState,

        login: async (email, password) => {
          set({ isLoading: true, error: null });
          try {
            const response = await fetch('/api/auth/login', {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({ email, password }),
            });

            if (!response.ok) {
              throw new Error('Login failed');
            }

            const { user, token } = await response.json();

            set({
              user,
              token,
              isAuthenticated: true,
              isLoading: false,
            });
          } catch (error) {
            set({
              error: error instanceof Error ? error.message : 'Login failed',
              isLoading: false,
            });
          }
        },

        logout: () => {
          set(initialState);
        },

        updateUser: (updates) => {
          set((state) => {
            if (state.user) {
              state.user = { ...state.user, ...updates };
            }
          });
        },

        clearError: () => {
          set({ error: null });
        },
      })),
      {
        name: 'auth-storage',
        partialize: (state) => ({
          user: state.user,
          token: state.token,
          isAuthenticated: state.isAuthenticated,
        }),
      }
    ),
    { name: 'auth-store' }
  )
);

// 셀렉터
export const selectUser = (state: AuthStore) => state.user;
export const selectIsAuthenticated = (state: AuthStore) => state.isAuthenticated;
export const selectIsAdmin = (state: AuthStore) => state.user?.role === 'admin';
```

## React Query 서버 상태

```typescript
// src/hooks/queries/use-users.ts
import {
  useQuery,
  useMutation,
  useQueryClient,
  type UseQueryOptions,
} from '@tanstack/react-query';
import { api } from '@/lib/api';

// 타입
interface User {
  id: string;
  email: string;
  name: string;
}

interface CreateUserInput {
  email: string;
  name: string;
  password: string;
}

interface UpdateUserInput {
  name?: string;
  email?: string;
}

// Query Keys
export const userKeys = {
  all: ['users'] as const,
  lists: () => [...userKeys.all, 'list'] as const,
  list: (filters: Record<string, any>) => [...userKeys.lists(), filters] as const,
  details: () => [...userKeys.all, 'detail'] as const,
  detail: (id: string) => [...userKeys.details(), id] as const,
};

// Queries
export function useUsers(
  filters?: Record<string, any>,
  options?: Omit<UseQueryOptions<User[]>, 'queryKey' | 'queryFn'>
) {
  return useQuery({
    queryKey: userKeys.list(filters ?? {}),
    queryFn: () => api.get<User[]>('/users', { params: filters }),
    ...options,
  });
}

export function useUser(
  id: string,
  options?: Omit<UseQueryOptions<User>, 'queryKey' | 'queryFn'>
) {
  return useQuery({
    queryKey: userKeys.detail(id),
    queryFn: () => api.get<User>(`/users/${id}`),
    enabled: !!id,
    ...options,
  });
}

// Mutations
export function useCreateUser() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: (input: CreateUserInput) =>
      api.post<User>('/users', input),
    onSuccess: () => {
      queryClient.invalidateQueries({ queryKey: userKeys.lists() });
    },
  });
}

export function useUpdateUser() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: ({ id, ...input }: UpdateUserInput & { id: string }) =>
      api.patch<User>(`/users/${id}`, input),
    onSuccess: (data) => {
      queryClient.setQueryData(userKeys.detail(data.id), data);
      queryClient.invalidateQueries({ queryKey: userKeys.lists() });
    },
  });
}

export function useDeleteUser() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: (id: string) => api.delete(`/users/${id}`),
    onSuccess: (_, id) => {
      queryClient.removeQueries({ queryKey: userKeys.detail(id) });
      queryClient.invalidateQueries({ queryKey: userKeys.lists() });
    },
  });
}
```

## 낙관적 업데이트

```typescript
// src/hooks/queries/use-todos.ts
import { useMutation, useQueryClient } from '@tanstack/react-query';

interface Todo {
  id: string;
  title: string;
  completed: boolean;
}

export function useToggleTodo() {
  const queryClient = useQueryClient();

  return useMutation({
    mutationFn: async (id: string) => {
      return api.patch<Todo>(`/todos/${id}/toggle`);
    },

    // 낙관적 업데이트
    onMutate: async (id) => {
      // 진행 중인 쿼리 취소
      await queryClient.cancelQueries({ queryKey: ['todos'] });

      // 이전 값 스냅샷
      const previousTodos = queryClient.getQueryData<Todo[]>(['todos']);

      // 낙관적으로 캐시 업데이트
      queryClient.setQueryData<Todo[]>(['todos'], (old) =>
        old?.map((todo) =>
          todo.id === id ? { ...todo, completed: !todo.completed } : todo
        )
      );

      // 롤백을 위한 컨텍스트 반환
      return { previousTodos };
    },

    // 에러 시 롤백
    onError: (err, id, context) => {
      if (context?.previousTodos) {
        queryClient.setQueryData(['todos'], context.previousTodos);
      }
    },

    // 성공/실패 관계없이 실행
    onSettled: () => {
      queryClient.invalidateQueries({ queryKey: ['todos'] });
    },
  });
}
```

## 전역 상태 + 서버 상태 통합

```typescript
// src/stores/app-store.ts
import { create } from 'zustand';

// UI 전역 상태
interface UIState {
  theme: 'light' | 'dark' | 'system';
  sidebarOpen: boolean;
  notifications: Notification[];
}

interface UIActions {
  setTheme: (theme: UIState['theme']) => void;
  toggleSidebar: () => void;
  addNotification: (notification: Omit<Notification, 'id'>) => void;
  removeNotification: (id: string) => void;
}

export const useUIStore = create<UIState & UIActions>((set) => ({
  theme: 'system',
  sidebarOpen: true,
  notifications: [],

  setTheme: (theme) => set({ theme }),

  toggleSidebar: () =>
    set((state) => ({ sidebarOpen: !state.sidebarOpen })),

  addNotification: (notification) =>
    set((state) => ({
      notifications: [
        ...state.notifications,
        { ...notification, id: crypto.randomUUID() },
      ],
    })),

  removeNotification: (id) =>
    set((state) => ({
      notifications: state.notifications.filter((n) => n.id !== id),
    })),
}));

// 사용 예시
function App() {
  const { theme, sidebarOpen, toggleSidebar } = useUIStore();
  const { data: user } = useUser('current');
  const { data: todos } = useTodos();

  return (
    <Layout sidebar={sidebarOpen} onToggle={toggleSidebar}>
      <UserProfile user={user} />
      <TodoList todos={todos} />
    </Layout>
  );
}
```

## 상태 디버깅

```typescript
// src/lib/debug.ts
import { useEffect } from 'react';

// Zustand 상태 로깅
export function useStoreLogger<T>(
  store: T,
  name: string
) {
  useEffect(() => {
    if (process.env.NODE_ENV === 'development') {
      console.group(`[${name}] State Update`);
      console.log(store);
      console.groupEnd();
    }
  }, [store, name]);
}

// React Query 상태 확인
export function useQueryLogger() {
  const queryClient = useQueryClient();

  useEffect(() => {
    if (process.env.NODE_ENV === 'development') {
      const cache = queryClient.getQueryCache();
      console.log('Query Cache:', cache.getAll());
    }
  }, [queryClient]);
}
```

## 출력 형식

```
📊 상태 관리 설정 완료

전역 상태 (Zustand):
├── auth-store
│   ├── user
│   ├── token
│   └── isAuthenticated
└── ui-store
    ├── theme
    ├── sidebarOpen
    └── notifications

서버 상태 (React Query):
├── users
│   ├── list (캐시: 5분)
│   └── detail (캐시: 10분)
├── todos
│   └── 낙관적 업데이트 적용
└── products
    └── 무한 스크롤 지원

미들웨어:
✅ persist (localStorage)
✅ devtools (Redux DevTools)
✅ immer (불변성)

DevTools:
- Zustand: Redux DevTools 연동
- React Query: ReactQueryDevtools

패턴:
- 전역 상태: 클라이언트 UI 상태
- 서버 상태: API 데이터 (React Query)
```

## 관련 명령어

- `/frontend-component` - 컴포넌트 개발
- `/test-unit` - 단위 테스트
- `/api-client-gen` - API 클라이언트
