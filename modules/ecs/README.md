# modules/ecs

## 상태

미구현. 이 문서는 계획만 기록하며 Terraform 코드(`.tf`)는 아직 없습니다.

## 책임

- 만드는 것: 리전 ALB, ECS Fargate 서비스, Auto Scaling 정책.
- 샘플 앱 컨테이너 이미지는 변수(`container_image`)로 받으며, 이미지 값은 아직 정하지 않았고 변수 추가 시 정합니다.
- 만들지 않는 것: VPC·서브넷·보안 그룹([`modules/network`](../network/README.md)), ElastiCache·Aurora·DynamoDB, CloudFront·WAF, Route53 레코드.

## 사용 루트

`envs/<region>` (`envs/us-east-1`, `envs/eu-west-1`, `envs/ap-northeast-2`)

## 계획된 입력·출력

수치 기본값이 필요한 입력은 [`docs/capacity.md`](../../docs/capacity.md)의 ECS 태스크 수 절에서 도출해 정할 예정이며, 이 문서에는 기본값을 적지 않습니다.

### 입력 (예정)

| 이름 | 설명 |
|---|---|
| `name` | 리소스 이름 접두사 |
| `vpc_id` | ALB와 서비스를 배치할 VPC ID |
| `public_subnet_ids` | ALB용 공용 서브넷 ID 목록 |
| `private_subnet_ids` | ECS 태스크용 사설 서브넷 ID 목록 |
| `alb_security_group_id` | ALB 보안 그룹 ID |
| `service_security_group_id` | ECS 서비스 보안 그룹 ID |
| `container_image` | 샘플 앱 컨테이너 이미지 |
| `container_port` | 샘플 앱 컨테이너 포트 |
| `desired_count` | ECS 서비스 희망 태스크 수 |
| `min_capacity` | Auto Scaling 최소 태스크 수 |
| `max_capacity` | Auto Scaling 최대 태스크 수 |
| `cpu` | Fargate 태스크 CPU |
| `memory` | Fargate 태스크 메모리 |
| `tags` | 공통 태그 |

### 출력 (예정)

| 이름 | 설명 |
|---|---|
| `alb_dns_name` | ALB DNS 이름 |
| `alb_zone_id` | ALB 호스팅 영역 ID |
| `cluster_name` | ECS 클러스터 이름 |
| `service_name` | ECS 서비스 이름 |
| `target_group_arn` | ALB 대상 그룹 ARN |

## 관련 문서

- [용어집](../../GLOSSARY.md)
- [용량 산정](../../docs/capacity.md)
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
