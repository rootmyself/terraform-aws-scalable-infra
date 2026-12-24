# modules/network

## 상태

미구현. 이 문서는 계획만 기록하며 Terraform 코드(`.tf`)는 아직 없습니다.

## 책임

- 만드는 것: 리전 VPC, Multi-AZ 서브넷, 보안 그룹.
- 만들지 않는 것: `envs/global`의 전역 리소스(Route53, CloudFront, WAF), ALB·ECS 같은 워크로드 리소스, ElastiCache·Aurora·DynamoDB 같은 데이터 저장소.

## 사용 루트

`envs/<region>` (`envs/us-east-1`, `envs/eu-west-1`, `envs/ap-northeast-2`)

## 계획된 입력·출력

수치 기본값이 필요한 입력은 [`docs/capacity.md`](../../docs/capacity.md)에서 도출해 정할 예정이며, 이 문서에는 기본값을 적지 않습니다.

### 입력 (예정)

| 이름 | 설명 |
|---|---|
| `name` | 리소스 이름 접두사 |
| `vpc_cidr` | VPC CIDR 대역 |
| `availability_zones` | 서브넷을 배치할 가용 영역 목록 |
| `public_subnet_cidrs` | 공용 서브넷 CIDR 목록 |
| `private_subnet_cidrs` | 사설 서브넷 CIDR 목록 |
| `tags` | 공통 태그 |

### 출력 (예정)

| 이름 | 설명 |
|---|---|
| `vpc_id` | 생성한 VPC의 ID |
| `public_subnet_ids` | 공용 서브넷 ID 목록 |
| `private_subnet_ids` | 사설 서브넷 ID 목록 |
| `security_group_ids` | 워크로드·데이터 저장소용 보안 그룹 ID 맵 |

## 관련 문서

- [용어집](../../GLOSSARY.md)
- [용량 산정](../../docs/capacity.md)
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
