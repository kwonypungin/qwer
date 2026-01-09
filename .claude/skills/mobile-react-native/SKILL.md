---
name: mobile-react-native
description: "React Native 모바일 앱 개발. 크로스 플랫폼, 네이티브 모듈, 내비게이션, 상태 관리. Use for mobile app development. Keywords: react-native, mobile, ios, android, expo."
---

# React Native Mobile Development

크로스 플랫폼 모바일 앱을 개발합니다.

## 서브에이전트 연동

```yaml
agents:
  - name: screen-designer
    trigger: 화면 설계 시
    role: 모바일 UI/UX 구현

  - name: navigation-builder
    trigger: 내비게이션 설계 시
    role: 앱 내비게이션 구조 설계

  - name: native-bridge
    trigger: 네이티브 연동 시
    role: 네이티브 모듈 브릿지 구현
```

## 프로젝트 구조

```
mobile-app/
├── src/
│   ├── app/                    # Expo Router 페이지
│   │   ├── (tabs)/
│   │   │   ├── index.tsx
│   │   │   ├── profile.tsx
│   │   │   └── settings.tsx
│   │   ├── (auth)/
│   │   │   ├── login.tsx
│   │   │   └── register.tsx
│   │   ├── _layout.tsx
│   │   └── +not-found.tsx
│   ├── components/
│   │   ├── ui/
│   │   └── features/
│   ├── hooks/
│   ├── stores/
│   ├── services/
│   ├── utils/
│   └── constants/
├── assets/
├── app.json
└── package.json
```

## Expo Router 설정

```typescript
// src/app/_layout.tsx
import { Stack } from 'expo-router';
import { StatusBar } from 'expo-status-bar';
import { ThemeProvider } from '@/providers/theme';
import { AuthProvider } from '@/providers/auth';
import { QueryProvider } from '@/providers/query';

export default function RootLayout() {
  return (
    <QueryProvider>
      <AuthProvider>
        <ThemeProvider>
          <StatusBar style="auto" />
          <Stack
            screenOptions={{
              headerShown: false,
            }}
          >
            <Stack.Screen name="(tabs)" />
            <Stack.Screen
              name="(auth)"
              options={{ presentation: 'modal' }}
            />
          </Stack>
        </ThemeProvider>
      </AuthProvider>
    </QueryProvider>
  );
}

// src/app/(tabs)/_layout.tsx
import { Tabs } from 'expo-router';
import { Home, User, Settings } from 'lucide-react-native';
import { useTheme } from '@/hooks/use-theme';

export default function TabsLayout() {
  const { colors } = useTheme();

  return (
    <Tabs
      screenOptions={{
        tabBarActiveTintColor: colors.primary,
        tabBarInactiveTintColor: colors.gray,
        headerShown: true,
        tabBarStyle: {
          backgroundColor: colors.background,
          borderTopColor: colors.border,
        },
      }}
    >
      <Tabs.Screen
        name="index"
        options={{
          title: '홈',
          tabBarIcon: ({ color, size }) => <Home color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="profile"
        options={{
          title: '프로필',
          tabBarIcon: ({ color, size }) => <User color={color} size={size} />,
        }}
      />
      <Tabs.Screen
        name="settings"
        options={{
          title: '설정',
          tabBarIcon: ({ color, size }) => <Settings color={color} size={size} />,
        }}
      />
    </Tabs>
  );
}
```

## 컴포넌트

```typescript
// src/components/ui/Button.tsx
import { TouchableOpacity, Text, ActivityIndicator, ViewStyle, TextStyle } from 'react-native';
import { forwardRef } from 'react';
import { cva, type VariantProps } from 'class-variance-authority';
import { cn } from '@/utils/cn';

const buttonVariants = cva(
  'flex-row items-center justify-center rounded-lg',
  {
    variants: {
      variant: {
        default: 'bg-primary',
        secondary: 'bg-secondary',
        outline: 'border border-primary bg-transparent',
        ghost: 'bg-transparent',
        destructive: 'bg-destructive',
      },
      size: {
        default: 'h-12 px-6',
        sm: 'h-10 px-4',
        lg: 'h-14 px-8',
        icon: 'h-12 w-12',
      },
    },
    defaultVariants: {
      variant: 'default',
      size: 'default',
    },
  }
);

const textVariants = cva('font-semibold', {
  variants: {
    variant: {
      default: 'text-primary-foreground',
      secondary: 'text-secondary-foreground',
      outline: 'text-primary',
      ghost: 'text-primary',
      destructive: 'text-destructive-foreground',
    },
    size: {
      default: 'text-base',
      sm: 'text-sm',
      lg: 'text-lg',
      icon: 'text-base',
    },
  },
  defaultVariants: {
    variant: 'default',
    size: 'default',
  },
});

interface ButtonProps extends VariantProps<typeof buttonVariants> {
  onPress?: () => void;
  disabled?: boolean;
  loading?: boolean;
  children: React.ReactNode;
  className?: string;
  textClassName?: string;
}

export const Button = forwardRef<TouchableOpacity, ButtonProps>(
  (
    {
      variant,
      size,
      onPress,
      disabled,
      loading,
      children,
      className,
      textClassName,
    },
    ref
  ) => {
    return (
      <TouchableOpacity
        ref={ref}
        className={cn(
          buttonVariants({ variant, size }),
          disabled && 'opacity-50',
          className
        )}
        onPress={onPress}
        disabled={disabled || loading}
        activeOpacity={0.7}
      >
        {loading ? (
          <ActivityIndicator
            color={variant === 'outline' || variant === 'ghost' ? '#007AFF' : '#FFFFFF'}
          />
        ) : typeof children === 'string' ? (
          <Text className={cn(textVariants({ variant, size }), textClassName)}>
            {children}
          </Text>
        ) : (
          children
        )}
      </TouchableOpacity>
    );
  }
);
```

## 화면 구현

```typescript
// src/app/(tabs)/index.tsx
import { View, FlatList, RefreshControl } from 'react-native';
import { useRouter } from 'expo-router';
import { usePosts } from '@/hooks/queries/use-posts';
import { PostCard } from '@/components/features/PostCard';
import { EmptyState } from '@/components/ui/EmptyState';
import { ErrorState } from '@/components/ui/ErrorState';

export default function HomeScreen() {
  const router = useRouter();
  const {
    data,
    isLoading,
    isError,
    refetch,
    isRefetching,
    fetchNextPage,
    hasNextPage,
    isFetchingNextPage,
  } = usePosts();

  const posts = data?.pages.flatMap((page) => page.data) ?? [];

  if (isLoading) {
    return <LoadingState />;
  }

  if (isError) {
    return <ErrorState onRetry={refetch} />;
  }

  return (
    <View className="flex-1 bg-background">
      <FlatList
        data={posts}
        keyExtractor={(item) => item.id}
        renderItem={({ item }) => (
          <PostCard
            post={item}
            onPress={() => router.push(`/posts/${item.id}`)}
          />
        )}
        refreshControl={
          <RefreshControl
            refreshing={isRefetching}
            onRefresh={refetch}
          />
        }
        onEndReached={() => {
          if (hasNextPage && !isFetchingNextPage) {
            fetchNextPage();
          }
        }}
        onEndReachedThreshold={0.5}
        ListEmptyComponent={<EmptyState message="아직 게시물이 없습니다" />}
        ListFooterComponent={
          isFetchingNextPage ? <ActivityIndicator /> : null
        }
        contentContainerStyle={{ padding: 16, gap: 16 }}
      />
    </View>
  );
}

// src/app/(auth)/login.tsx
import { View, Text } from 'react-native';
import { useForm, Controller } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useRouter } from 'expo-router';
import { Input } from '@/components/ui/Input';
import { Button } from '@/components/ui/Button';
import { useAuth } from '@/hooks/use-auth';

const loginSchema = z.object({
  email: z.string().email('유효한 이메일을 입력하세요'),
  password: z.string().min(8, '비밀번호는 8자 이상이어야 합니다'),
});

type LoginForm = z.infer<typeof loginSchema>;

export default function LoginScreen() {
  const router = useRouter();
  const { login, isLoading } = useAuth();

  const { control, handleSubmit, formState: { errors } } = useForm<LoginForm>({
    resolver: zodResolver(loginSchema),
  });

  const onSubmit = async (data: LoginForm) => {
    try {
      await login(data.email, data.password);
      router.replace('/(tabs)');
    } catch (error) {
      // 에러 처리
    }
  };

  return (
    <View className="flex-1 bg-background p-6 justify-center">
      <Text className="text-3xl font-bold text-center mb-8">로그인</Text>

      <Controller
        control={control}
        name="email"
        render={({ field: { onChange, onBlur, value } }) => (
          <Input
            label="이메일"
            placeholder="email@example.com"
            keyboardType="email-address"
            autoCapitalize="none"
            value={value}
            onChangeText={onChange}
            onBlur={onBlur}
            error={errors.email?.message}
          />
        )}
      />

      <Controller
        control={control}
        name="password"
        render={({ field: { onChange, onBlur, value } }) => (
          <Input
            label="비밀번호"
            placeholder="********"
            secureTextEntry
            value={value}
            onChangeText={onChange}
            onBlur={onBlur}
            error={errors.password?.message}
          />
        )}
      />

      <Button
        onPress={handleSubmit(onSubmit)}
        loading={isLoading}
        className="mt-6"
      >
        로그인
      </Button>

      <Button
        variant="ghost"
        onPress={() => router.push('/(auth)/register')}
        className="mt-4"
      >
        계정이 없으신가요? 회원가입
      </Button>
    </View>
  );
}
```

## 출력 형식

```
📱 React Native 앱 설정 완료

프레임워크: Expo (SDK 50)
라우터: Expo Router v3

구조:
├── (tabs) - 탭 내비게이션
│   ├── 홈
│   ├── 프로필
│   └── 설정
└── (auth) - 인증 모달
    ├── 로그인
    └── 회원가입

컴포넌트:
✅ Button (variants: default, outline, ghost)
✅ Input (with validation)
✅ Card
✅ EmptyState
✅ ErrorState

기능:
✅ 인증 (JWT)
✅ 상태 관리 (Zustand)
✅ 서버 상태 (React Query)
✅ 폼 검증 (React Hook Form + Zod)
✅ 테마 (다크모드)

빌드:
- iOS: eas build --platform ios
- Android: eas build --platform android
```

## 관련 명령어

- `/frontend-state` - 상태 관리
- `/frontend-component` - 컴포넌트
- `/api-client-gen` - API 클라이언트
