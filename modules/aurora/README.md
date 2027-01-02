# modules/aurora

## 상태

구현 완료. `envs/global`·`envs/<region>` 루트에서의 조립은 아직 하지 않았습니다(#15). 실제 AWS에 대한 `terraform plan`·`apply`는 실행하지 않았으므로 실제 AWS 동작은 검증되지 않았고, 검증은 `terraform validate`와 `mock_provider`를 쓰는 `terraform test`까지입니다.

## 책임

- 만드는 것: `writer` 역할은 Aurora Global Database의 전역 클러스터와 쓰기 리전의 리전 클러스터, `reader` 역할은 다른 리전에서 전역 클러스터에 합류하는 읽기 전용 보조 클러스터. 두 역할 모두 DB 서브넷 그룹과 리전 인스턴스를 만든다.
- 만들지 않는 것: VPC·서브넷·보안 그룹([`modules/network`](../network/README.md)), KMS 키 생성, Secrets Manager 비밀 관리·회전, 스키마·데이터 마이그레이션, DynamoDB·ElastiCache, RDS Proxy(ADR-0004 미결), 쓰기 전달(write forwarding).
- ADR-0003이 미결이므로 쓰기 리전을 가정하지 않는다. `role`은 기본값이 없고 루트가 리전별 역할을 정해 넘긴다.

## 사용 루트

쓰기 리전이 아직 정해지지 않아 루트 조립은 확정되지 않았습니다. 루트가 정해지면 `writer` 역할을 쓰기 리전 루트에서, `reader` 역할을 나머지 리전 루트에서 각각 호출합니다. **writer를 먼저 적용해 `global_cluster_id` 출력을 만든 뒤 reader를 적용해야 합니다.** reader는 writer의 `global_cluster_id`를 입력으로 받습니다.

## 비밀번호와 키 책임

- Aurora Global Database는 Secrets Manager 관리형 비밀번호를 지원하지 않으므로 이 모듈은 `master_password_wo`와 `master_password_wo_version`만 사용한다. `master_password`는 쓰지 않는다.
- `master_password_wo`는 `ephemeral = true`, `sensitive = true`인 write-only 입력이며 Terraform 상태에 저장되지 않는다. 호출하는 루트가 비밀 저장소나 CI에서 값을 주입할 책임이 있고, 이 모듈은 비밀 생성·회전·저장을 하지 않는다. 비밀번호를 바꿀 때는 호출자가 `master_password_wo_version`을 올린다.
- writer는 `master_username`·`master_password_wo`·`master_password_wo_version`이 필수이고, reader는 모두 `null`이어야 한다. 값의 존재 여부는 변수 validation이 검사하며 비밀번호 값은 오류 메시지나 출력에 남기지 않는다.
- 저장 암호화는 전역·리전 클러스터 모두 켠다. `kms_key_id`는 writer에서 선택 사항이고, 다른 리전의 암호화된 보조 클러스터를 만들기 위해 reader에서는 그 리전의 키가 필수다. KMS 키 생성은 이 모듈 범위 밖이다.
- `engine_version`, `engine`, `port`는 writer와 reader에 같은 값을 넘겨야 한다. 모듈 인스턴스 간 값을 대조할 수는 없으므로 호출 루트가 맞춘다.

## 입력·출력

용량 산정에서 도출하는 입력 기본값은 [`docs/capacity.md`](../../docs/capacity.md)의 Aurora 절에서 정하며, 이 문서에는 기본값을 적지 않습니다.

### 입력

| 이름 | 설명 |
|---|---|
| `name` | 리소스 이름 접두사(RDS 식별자 규칙과 접미사 길이를 만족하도록 50자 이하) |
| `role` | 리전 클러스터 역할(`writer` 또는 `reader`, 기본값 없음) |
| `engine` | Aurora 엔진(`aurora-mysql` 또는 `aurora-postgresql`, 필수) |
| `engine_version` | Aurora 엔진 버전(필수, writer와 reader가 같아야 함) |
| `port` | 데이터베이스 포트(필수, `modules/network`의 `aurora_port`와 같아야 함) |
| `subnet_ids` | 서브넷 ID 목록(서로 다른 서브넷 3개 이상) |
| `availability_zones` | 인스턴스를 배치할 가용 영역 목록(서로 다른 가용 영역 2개 이상, 인덱스 나머지 연산으로 분산) |
| `security_group_ids` | 보안 그룹 ID 목록(서로 다른 보안 그룹 1개 이상) |
| `global_cluster_id` | 합류할 전역 클러스터 ID(reader 필수, writer는 `null`) |
| `master_username` | 마스터 사용자 이름(writer 필수, reader는 `null`) |
| `master_password_wo` | 마스터 비밀번호 write-only 값(writer 필수, reader는 `null`, ephemeral·sensitive) |
| `master_password_wo_version` | 비밀번호 버전 번호(writer 필수, reader는 `null`) |
| `kms_key_id` | 저장 암호화용 KMS 키 ID(writer 선택, reader 필수) |
| `instance_class` | 인스턴스 클래스([`docs/capacity.md`](../../docs/capacity.md) Aurora 절에서 도출) |
| `instance_count` | 리전별 인스턴스 수(2~16 정수, [`docs/capacity.md`](../../docs/capacity.md) Aurora 절에서 도출) |
| `tags` | 공통 태그 |

### 출력

| 이름 | 설명 |
|---|---|
| `global_cluster_id` | 전역 클러스터 ID(writer는 생성한 ID, reader는 입력 ID) |
| `writer_endpoint` | 쓰기 리전의 쓰기 엔드포인트(reader 역할에서는 null) |
| `reader_endpoint` | 읽기 엔드포인트 |
| `port` | 데이터베이스 포트 |

## 관련 문서

- [용어집](../../GLOSSARY.md) — 쓰기 리전, 읽기 리전
- [용량 산정](../../docs/capacity.md) — Aurora 절
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
- [ADR 0003. Aurora 쓰기 리전 선택](../../docs/adr/0003-aurora-write-region.md) — 제안됨(미결)
- [ADR 0004. RDS Proxy 도입 여부](../../docs/adr/0004-rds-proxy.md) — 제안됨(미결)
