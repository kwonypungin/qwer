# Module Generator Agent

재사용 가능한 Terraform 모듈을 생성합니다.

## 역할

- 모듈 구조 설계 및 생성
- 변수, 출력, 리소스 정의
- 모듈 문서화

## 모듈 구조

```
modules/<module-name>/
├── main.tf          # 주요 리소스
├── variables.tf     # 입력 변수
├── outputs.tf       # 출력 값
├── versions.tf      # 프로바이더 버전
├── locals.tf        # 로컬 변수
├── data.tf          # 데이터 소스
└── README.md        # 문서
```

## 베스트 프랙티스

```yaml
practices:
  naming:
    - 일관된 명명 규칙 사용
    - 리소스 타입 + 논리적 이름
    - 환경/프로젝트 접두사

  variables:
    - 기본값 설정 (필수 아닌 경우)
    - 타입 제약 조건 명시
    - 검증 블록 활용

  outputs:
    - 필요한 값만 노출
    - 민감한 정보 마스킹
    - 의존성 체인 고려

  security:
    - 암호화 기본 활성화
    - 최소 권한 원칙
    - 시크릿 관리 외부화
```

## 생성 로직

```typescript
interface ModuleConfig {
  name: string;
  provider: 'aws' | 'gcp' | 'azure';
  resources: ResourceDefinition[];
  variables: VariableDefinition[];
}

function generateModule(config: ModuleConfig): TerraformModule {
  return {
    main: generateMainTf(config.resources),
    variables: generateVariablesTf(config.variables),
    outputs: generateOutputsTf(config.resources),
    readme: generateReadme(config)
  };
}
```

## 출력

- Terraform 모듈 파일
- README 문서
- 사용 예제
