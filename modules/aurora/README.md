# modules/aurora

## 상태

미구현. 이 문서는 계획만 기록하며 Terraform 코드(`.tf`)는 아직 없습니다.

## 책임

- 만드는 것: Aurora Global Database의 전역 클러스터와 리전 클러스터(쓰기 리전의 쓰기 인스턴스, 읽기 리전의 읽기 인스턴스).
- 만들지 않는 것: 스키마·데이터 마이그레이션, DynamoDB·ElastiCache, RDS Proxy(도입 여부는 ADR-0004에서 미결이므로 이 모듈 계획에 확정하지 않습니다).
- 쓰기 리전 위치는 ADR-0003에서 아직 정하지 않았으므로 특정 리전을 가정하지 않습니다.

## 사용 루트

쓰기 리전이 미결이므로 사용 루트도 확정되지 않았습니다. 전역 구성을 `envs/global`에 두고 리전 클러스터를 `envs/<region>`에 둘지, 각 `envs/<region>`이 쓰기 리전·읽기 리전 역할을 나눌지 ADR-0003 결정 후 정합니다.

## 계획된 입력·출력

수치 기본값이 필요한 입력은 [`docs/capacity.md`](../../docs/capacity.md)의 Aurora 절에서 도출해 정할 예정이며, 이 문서에는 기본값을 적지 않습니다.

### 입력 (예정)

| 이름 | 설명 |
|---|---|
| `name` | 전역 클러스터와 리전 클러스터 이름 접두사 |
| `role` | 리전 클러스터 역할(쓰기 리전 또는 읽기 리전), ADR-0003 결정 후 확정 |
| `subnet_ids` | 리전 클러스터용 서브넷 ID 목록 |
| `security_group_ids` | 리전 클러스터용 보안 그룹 ID 목록 |
| `instance_class` | 리전 인스턴스 클래스 |
| `instance_count` | 리전별 인스턴스 수 |
| `tags` | 공통 태그 |

### 출력 (예정)

| 이름 | 설명 |
|---|---|
| `global_cluster_id` | 전역 클러스터 ID |
| `writer_endpoint` | 쓰기 리전의 쓰기 엔드포인트 |
| `reader_endpoint` | 읽기 엔드포인트 |
| `port` | 데이터베이스 포트 |

## 관련 문서

- [용어집](../../GLOSSARY.md) — 쓰기 리전, 읽기 리전
- [용량 산정](../../docs/capacity.md) — Aurora 절
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
- [ADR 0003. Aurora 쓰기 리전 선택](../../docs/adr/0003-aurora-write-region.md) — 제안됨(미결)
- [ADR 0004. RDS Proxy 도입 여부](../../docs/adr/0004-rds-proxy.md) — 제안됨(미결)
