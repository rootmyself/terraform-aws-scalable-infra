# modules/cache

## 상태

구현 완료. `envs/<region>` 루트에서의 조립은 아직 하지 않았습니다(#15).

## 책임

- 만드는 것: 리전별 ElastiCache Redis 캐시(replication group, cluster mode disabled)와 캐시 서브넷 그룹.
- 만들지 않는 것: VPC·서브넷·보안 그룹([`modules/network`](../network/README.md)), Aurora·DynamoDB 같은 영속 저장소, ECS 서비스.
- 저장 암호화에는 AWS 관리형 키를 쓰며 KMS CMK는 이 모듈 범위 밖입니다. 전송 암호화는 켜지만 auth token의 시크릿 전달·회전 설계도 범위 밖이라 두지 않습니다.

## 사용 루트

`envs/<region>` (`envs/us-east-1`, `envs/eu-west-1`, `envs/ap-northeast-2`)

## 입력·출력

용량 산정에서 도출하는 입력 기본값은 [`docs/capacity.md`](../../docs/capacity.md)에서 정하며, 이 문서에는 적지 않습니다.

### 입력

| 이름 | 설명 |
|---|---|
| `name` | 리소스 이름 접두사 |
| `subnet_ids` | 캐시 노드를 배치할 서브넷 ID 목록(서로 다른 서브넷 3개 이상) |
| `security_group_ids` | 캐시에 연결할 보안 그룹 ID 목록(서로 다른 보안 그룹 1개 이상) |
| `node_type` | 캐시 노드 타입 |
| `replica_count` | 읽기 복제본 수(1~5 정수) |
| `port` | ElastiCache Redis 포트(기본값 6379) |
| `tags` | 공통 태그 |

### 출력

| 이름 | 설명 |
|---|---|
| `primary_endpoint_address` | 쓰기 요청용 기본 엔드포인트 주소 |
| `reader_endpoint_address` | 읽기 요청용 엔드포인트 주소 |
| `port` | Redis 포트 |

## 관련 문서

- [용어집](../../GLOSSARY.md)
- [용량 산정](../../docs/capacity.md)
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
