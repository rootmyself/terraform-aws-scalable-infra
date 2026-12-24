# modules/cache

## 상태

미구현. 이 문서는 계획만 기록하며 Terraform 코드(`.tf`)는 아직 없습니다.

## 책임

- 만드는 것: 리전별 ElastiCache Redis 캐시 클러스터.
- 만들지 않는 것: Aurora·DynamoDB 같은 영속 저장소, VPC·서브넷·보안 그룹([`modules/network`](../network/README.md)), ECS 서비스.

## 사용 루트

`envs/<region>` (`envs/us-east-1`, `envs/eu-west-1`, `envs/ap-northeast-2`)

## 계획된 입력·출력

수치 기본값이 필요한 입력은 [`docs/capacity.md`](../../docs/capacity.md)의 ElastiCache Redis 절에서 도출해 정할 예정이며, 이 문서에는 기본값을 적지 않습니다.

### 입력 (예정)

| 이름 | 설명 |
|---|---|
| `name` | 캐시 클러스터 이름 접두사 |
| `subnet_ids` | 캐시 노드를 배치할 서브넷 ID 목록 |
| `security_group_ids` | 캐시에 연결할 보안 그룹 ID 목록 |
| `node_type` | 캐시 노드 타입 |
| `replica_count` | 읽기 복제본 수 |
| `tags` | 공통 태그 |

### 출력 (예정)

| 이름 | 설명 |
|---|---|
| `primary_endpoint_address` | 쓰기 요청용 기본 엔드포인트 주소 |
| `reader_endpoint_address` | 읽기 요청용 엔드포인트 주소 |
| `port` | Redis 포트 |

## 관련 문서

- [용어집](../../GLOSSARY.md)
- [용량 산정](../../docs/capacity.md)
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
