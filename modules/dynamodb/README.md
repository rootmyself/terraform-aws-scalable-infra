# modules/dynamodb

## 상태

미구현. 이 문서는 계획만 기록하며 Terraform 코드(`.tf`)는 아직 없습니다.

## 책임

- 만드는 것: `sessions`·`feed` DynamoDB Global Table과 전 리전 쓰기 복제.
- 만들지 않는 것: Aurora·ElastiCache, 애플리케이션 접근 코드, 개인정보 보존·삭제 정책 구현.
- 개인정보의 리전 간 복제 범위와 보존 기간은 ADR-0005에서 미결이므로 이 모듈 계획에서 확정하지 않습니다.

## 사용 루트

`envs/<region>` (`envs/us-east-1`, `envs/eu-west-1`, `envs/ap-northeast-2`)

## 계획된 입력·출력

수치 기본값이 필요한 입력은 [`docs/capacity.md`](../../docs/capacity.md)의 DynamoDB 절에서 도출해 정할 예정이며, 이 문서에는 기본값을 적지 않습니다.

### 입력 (예정)

| 이름 | 설명 |
|---|---|
| `name` | 테이블 이름 접두사 |
| `billing_mode` | DynamoDB 처리량 과금 방식 |
| `sessions_hash_key` | `sessions` 테이블 파티션 키 이름 |
| `feed_hash_key` | `feed` 테이블 파티션 키 이름 |
| `sessions_read_capacity` | `sessions` 테이블 읽기 용량 |
| `sessions_write_capacity` | `sessions` 테이블 쓰기 용량 |
| `feed_read_capacity` | `feed` 테이블 읽기 용량 |
| `feed_write_capacity` | `feed` 테이블 쓰기 용량 |
| `tags` | 공통 태그 |

### 출력 (예정)

| 이름 | 설명 |
|---|---|
| `sessions_table_name` | `sessions` 테이블 이름 |
| `sessions_table_arn` | `sessions` 테이블 ARN |
| `feed_table_name` | `feed` 테이블 이름 |
| `feed_table_arn` | `feed` 테이블 ARN |

## 관련 문서

- [용어집](../../GLOSSARY.md)
- [용량 산정](../../docs/capacity.md) — DynamoDB 절
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0005. GDPR 대응 처리](../../docs/adr/0005-gdpr-handling.md) — 제안됨(미결)
