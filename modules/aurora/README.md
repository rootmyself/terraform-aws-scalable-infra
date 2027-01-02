# modules/aurora

## 상태

구현 완료. `envs/global`·`envs/<region>` 루트에서의 조립은 아직 하지 않았습니다(#15). 실제 AWS에 대한 `terraform plan`·`apply`는 실행하지 않았으므로 실제 AWS 동작은 검증되지 않았고, 검증은 `terraform validate`와 `mock_provider`를 쓰는 `terraform test`까지입니다.

## 책임

- 만드는 것: `writer` 역할은 Aurora Global Database의 전역 클러스터와 쓰기 리전의 리전 클러스터, `reader` 역할은 다른 리전에서 전역 클러스터에 합류하는 읽기 전용 보조 클러스터. 두 역할 모두 DB 서브넷 그룹과 리전 인스턴스를 만든다.
- 만들지 않는 것: VPC·서브넷·보안 그룹([`modules/network`](../network/README.md)), KMS 키 생성, Secrets Manager 비밀 관리·회전, 스키마·데이터 마이그레이션, DynamoDB·ElastiCache, RDS Proxy(ADR-0004 미결), 쓰기 전달(write forwarding).
- ADR-0003이 미결이므로 쓰기 리전을 가정하지 않는다. `role`은 기본값이 없고 루트가 리전별 역할을 정해 넘긴다.
- `role`은 최초 프로비저닝 시점의 역할만 나타낸다. 장애 조치로 쓰기 리전이 바뀐 뒤에는 이 값을 서로 바꾸지 않는다. 실제 권한·승격은 AWS의 전역 클러스터 상태가 결정한다.

## 사용 루트

쓰기 리전이 아직 정해지지 않아 루트 조립은 확정되지 않았습니다. 루트가 정해지면 `writer` 역할을 쓰기 리전 루트에서, `reader` 역할을 나머지 리전 루트에서 각각 호출합니다. **writer를 먼저 적용해 `global_cluster_id` 출력을 만든 뒤 reader를 적용해야 합니다.** reader는 writer의 `global_cluster_id`와 writer가 있는 리전을 `source_region`으로 받습니다. 장애 조치 뒤 새 reader를 추가할 때는 `role` 라벨이 아니라 현재 AWS 전역 클러스터의 기본(primary) 클러스터가 있는 리전을 `source_region`으로 넘깁니다.

## 드리프트 보호와 업그레이드

- 엔진 업그레이드는 전역 클러스터가 소유한다. `aws_rds_cluster`는 `engine_version` 변경을 무시하므로 리전 클러스터가 전역 클러스터의 업그레이드를 다시 계획하지 않는다.
- AWS가 보조 클러스터에 채워 넣는 `replication_source_identifier`를 Terraform이 설정값 `null`로 지우지 않도록 `ignore_changes`에 둔다. 이 값을 지우는 변경은 보조 클러스터를 승격시킬 수 있다.
- `source_region`은 ForceNew(생성 시에만 사용)이므로 `ignore_changes`에 두어 입력이 바뀌어도 기존 클러스터를 교체하지 않는다. 새로 만드는 reader는 그 시점의 현재 기본 리전을 `source_region`으로 받는다.
- 리전 인스턴스의 `engine_version`은 리전 클러스터의 현재 `engine_version`을 따른다.
- reader 클러스터에 넘기는 `engine_version`은 생성 시점에만 쓰인다. 읽기 리전의 주 버전(major version) 업그레이드는 이 모듈이 다루지 않는다.

## 파괴 절차

이 모듈은 전역·리전 클러스터의 삭제 보호를 기본으로 켠다(`deletion_protection = true`). 장애 조치 뒤에는 `writer`·`reader` 입력 라벨이 실제 클러스터 역할과 일치하지 않을 수 있으므로 라벨 순서가 아니라 AWS 전역 클러스터의 현재 구성원을 기준으로 해체한다. 별도 state로 나뉜 루트들은 이 순서를 강제할 수 없다.

1. AWS에서 전역 클러스터의 현재 구성원을 조회해 어느 클러스터가 현재 기본(primary)이고 어느 클러스터가 보조(secondary)인지 확인한다.
2. 모든 루트에서 같은 준비 apply로 `deletion_protection = false`와 아직 쓰지 않은 새 `final_snapshot_identifier`를 함께 설정한다. provider는 삭제 시 state에서 `final_snapshot_identifier`를 읽으므로 destroy 단계에서 새 값을 넘기는 것으로는 부족하다. 준비 apply 뒤 AWS에서 각 클러스터의 삭제 보호가 실제로 꺼졌는지와 새 `final_snapshot_identifier`가 state에 반영됐는지 함께 확인한다. `skip_final_snapshot = false`라서 클러스터 삭제 시 최종 스냅샷이 남는다.
3. 현재 보조 클러스터를 모두 제거한다. 전역 클러스터를 소유하지 않은 루트는 그 루트에서 모듈을 제거해 적용한다. 전역 클러스터를 소유한 루트의 리전 클러스터는 장애 조치 뒤 보조가 되어 있을 수 있지만, 이 모듈에는 리전 클러스터만 제거하고 `aws_rds_global_cluster`는 남기는 입력이 없다. 이 단계는 그 루트에서 리전 클러스터 리소스만 대상으로 한 targeted destroy로 실행한다(예: `terraform destroy -target='module.<모듈명>.aws_rds_cluster.this'`). 이 대상 destroy는 클러스터에 종속된 인스턴스도 함께 제거하고, 클러스터가 의존하는 `aws_rds_global_cluster`와 서브넷 그룹은 state에 남긴다. provider가 삭제 전에 전역 클러스터에서 클러스터를 자동 분리하므로 이 순서로 보조를 제거할 수 있다. 실행 전 destroy plan에서 대상이 리전 클러스터와 인스턴스뿐인지 확인한다. 설정에 리전 클러스터가 남아 있으므로 이 루트에 일반 apply를 다시 실행하면 리전 클러스터가 다시 만들어지며, 최종 단계까지 일반 apply를 하지 않는다. AWS에서 직접 `remove-from-global-cluster`만 호출하면 provider refresh가 state의 `global_cluster_identifier`를 비우고 다음 plan이 기존 클러스터를 다시 연결하려다 `existing RDS Clusters cannot be added to an existing RDS Global Cluster` 오류로 실패하므로 수동 분리만으로는 이 단계를 대신할 수 없다.
4. 현재 기본 클러스터를 제거한다. 전역 클러스터 소유 루트의 리전 클러스터라면 3과 같은 targeted destroy를 쓰고, 다른 루트라면 그 루트에서 모듈을 제거해 적용한다. 보조 클러스터를 모두 제거하기 전에 기본 클러스터의 인스턴스를 줄이거나 제거하지 말고, 인스턴스를 제거하기 전에 대상을 확인한다.
5. 모든 구성원 클러스터가 제거된 뒤 전역 클러스터를 가진 루트에서 최종 단계를 실행한다. 준비 apply 이후 이 루트에서는 일반 apply를 하지 않았으므로, 루트 설정에서 Aurora 모듈 블록과 그 출력을 참조하는 부분만 제거하는 것이 유일한 설정 변경이다. 그 뒤 일반 `terraform plan`을 실행해 검토한 계획이 남은 Aurora 리소스(`aws_rds_global_cluster`와 서브넷 그룹)만 삭제하는지 확인하고, 그 계획을 적용한다. 같은 루트를 공유하는 네트워킹·애플리케이션 리소스는 삭제 대상에 포함되지 않아야 하며, 계획에 다른 리소스 삭제가 보이면 적용하지 않는다.

## 비밀번호와 키 책임

- Aurora Global Database는 Secrets Manager 관리형 비밀번호를 지원하지 않으므로 이 모듈은 `master_password_wo`와 `master_password_wo_version`만 사용한다. `master_password`는 쓰지 않는다.
- `master_password_wo`는 `ephemeral = true`, `sensitive = true`인 write-only 입력이며 Terraform 상태에 저장되지 않는다. 호출하는 루트가 비밀 저장소나 CI에서 값을 주입할 책임이 있고, 이 모듈은 비밀 생성·회전·저장을 하지 않는다. 비밀번호를 바꿀 때는 호출자가 `master_password_wo_version`을 올린다.
- writer는 `master_username`·`master_password_wo`·`master_password_wo_version`이 필수이고, reader는 모두 `null`이어야 한다. 값의 존재 여부는 변수 validation이 검사하며 비밀번호 값은 오류 메시지나 출력에 남기지 않는다.
- 저장 암호화는 전역·리전 클러스터 모두 켠다. `kms_key_id`는 writer에서 선택 사항이고, 다른 리전의 암호화된 보조 클러스터를 만들기 위해 reader에서는 그 리전의 키가 필수다. KMS 키 생성은 이 모듈 범위 밖이다.
- `engine_version`, `engine`, `port`는 writer와 reader에 같은 값을 넘겨야 한다. 모듈 인스턴스 간 값을 대조할 수는 없으므로 호출 루트가 맞춘다.

## 입력·출력

용량 산정에서 도출하는 입력 기본값의 근거는 [`docs/capacity.md`](../../docs/capacity.md)의 Aurora 절에 있다.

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
| `source_region` | 암호화된 복제 클러스터의 원본 리전(reader 필수, writer는 `null`) |
| `deletion_protection` | 전역·리전 클러스터의 삭제 보호 여부(기본값 `true`, `null` 불가) |
| `final_snapshot_identifier` | 최종 스냅샷 식별자(`null`이면 `<name>-<role>-final`, 1~63자 RDS 스냅샷 식별자 규칙) |
| `master_username` | 마스터 사용자 이름(writer 필수, reader는 `null`) |
| `master_password_wo` | 마스터 비밀번호 write-only 값(writer 필수, reader는 `null`, ephemeral·sensitive) |
| `master_password_wo_version` | 비밀번호 버전 번호(writer 필수, reader는 `null`) |
| `kms_key_id` | 저장 암호화용 KMS 키 ID(writer 선택, reader 필수) |
| `instance_class` | 인스턴스 클래스([`docs/capacity.md`](../../docs/capacity.md) Aurora 절에서 도출) |
| `instance_count` | 리전별 인스턴스 수(2~16 정수). 기본값 2는 [`docs/capacity.md`](../../docs/capacity.md) Aurora 절에서 도출하고, 16 상한은 용량 산정이 아니라 Aurora 클러스터당 인스턴스 한도(쓰기 1대 + Aurora Replica 15대)다 |
| `tags` | 공통 태그 |

`instance_count`에서는 기본값 2만 `docs/capacity.md`의 Aurora 절에서 도출한 값이고, 16 상한은 Aurora 한도다. 백업 보존 기간 7일은 `docs/capacity.md`에서 도출한 값이 아니라 운영 가정으로 둔 값이다.

### 출력

| 이름 | 설명 |
|---|---|
| `global_cluster_id` | 전역 클러스터 ID(writer는 생성한 ID, reader는 입력 ID) |
| `writer_endpoint` | 전역 클러스터의 쓰기 엔드포인트(writer는 장애 조치를 따라가는 `aws_rds_global_cluster.endpoint`, reader는 `null`) |
| `reader_endpoint` | 읽기 엔드포인트 |
| `port` | 데이터베이스 포트 |

## 관련 문서

- [용어집](../../GLOSSARY.md) — 쓰기 리전, 읽기 리전
- [용량 산정](../../docs/capacity.md) — Aurora 절
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
- [ADR 0003. Aurora 쓰기 리전 선택](../../docs/adr/0003-aurora-write-region.md) — 제안됨(미결)
- [ADR 0004. RDS Proxy 도입 여부](../../docs/adr/0004-rds-proxy.md) — 제안됨(미결)
