# modules/network

## 상태

구현 완료. `envs/<region>` 루트에서의 조립은 아직 하지 않았습니다(#15).

## 책임

- 만드는 것: 리전 VPC, Multi-AZ 서브넷, 인터넷·NAT 게이트웨이, 라우팅, 보안 그룹.
- 만들지 않는 것: `envs/global`의 전역 리소스(Route53, CloudFront, WAF), ALB·ECS 같은 워크로드 리소스, ElastiCache·Aurora·DynamoDB 같은 데이터 저장소.

## 사용 루트

`envs/<region>` (`envs/us-east-1`, `envs/eu-west-1`, `envs/ap-northeast-2`)

## 입력·출력

수치 기본값이 필요한 입력은 [`docs/capacity.md`](../../docs/capacity.md)에서 도출해 정하고, 이 문서에는 기본값을 적지 않습니다.

### 입력

| 이름 | 설명 |
|---|---|
| `name` | 리소스 이름 접두사 |
| `vpc_cidr` | VPC CIDR 대역 |
| `availability_zones` | 서브넷을 배치할 가용 영역 목록 |
| `public_subnet_cidrs` | 공용 서브넷 CIDR 목록(/27 이상 규모, 정렬한 순서로 availability_zones와 대응) |
| `private_subnet_cidrs` | 사설 서브넷 CIDR 목록(/24 이상 규모, 정렬한 순서로 availability_zones와 대응) |
| `container_port` | ECS 태스크 컨테이너 포트 |
| `aurora_port` | Aurora 데이터베이스 포트 |
| `redis_port` | ElastiCache Redis 포트(기본값 6379) |
| `tags` | 공통 태그 |

### 출력

| 이름 | 설명 |
|---|---|
| `vpc_id` | 생성한 VPC의 ID |
| `public_subnet_ids` | 공용 서브넷 ID 목록 |
| `private_subnet_ids` | 사설 서브넷 ID 목록 |
| `security_group_ids` | 워크로드·데이터 저장소용 보안 그룹 ID 맵(`alb`, `ecs`, `cache`, `aurora`) |

## 보안 그룹 트래픽

- `alb`: CloudFront 관리형 오리진 대역에서 443 인바운드, ECS로 `container_port` 아웃바운드.
- `ecs`: ALB에서 `container_port` 인바운드, NAT를 거쳐 443 아웃바운드, `cache`·`aurora`로 각 포트 아웃바운드.
- `cache`: ECS에서 `redis_port` 인바운드만. `aurora`: ECS에서 `aurora_port` 인바운드만. 둘 다 아웃바운드 규칙이 없습니다.
- 기본 보안 그룹은 규칙 없는 상태로 관리해 기본 허용 트래픽을 막습니다.

## 관련 문서

- [용어집](../../GLOSSARY.md)
- [용량 산정](../../docs/capacity.md)
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
