# modules/ecs

## 상태

구현 완료. `envs/<region>` 루트에서의 조립은 아직 하지 않았습니다(#15).

## 책임

- 만드는 것: 리전 ALB, ECS Fargate 서비스, Auto Scaling 정책.
- 컨테이너 이미지(`container_image`), 컨테이너 포트(`container_port`), ACM 인증서(`certificate_arn`) 값은 아직 정하지 않았으므로 변수에 기본값을 두지 않습니다.
- 컨테이너는 읽기 전용 루트 파일 시스템으로 실행하므로 샘플 앱 이미지가 쓰기 가능한 루트 디렉터리를 요구하면 안 됩니다.
- 만들지 않는 것: VPC·서브넷·보안 그룹([`modules/network`](../network/README.md)), ElastiCache·Aurora·DynamoDB, CloudFront·WAF, Route53 레코드.
- ALB 보안 그룹은 모든 CloudFront 배포가 공유하는 prefix list를 허용하므로 다른 배포가 WAF를 우회해 ALB에 닿을 수 있습니다. 오리진 검증(예: 비밀 헤더)은 `modules/edge`와 함께 결정해야 하며 리전 환경을 조립하기 전에 정하고 이 모듈에는 구현하지 않습니다.

## 사용 루트

`envs/<region>` (`envs/us-east-1`, `envs/eu-west-1`, `envs/ap-northeast-2`)

## 입력·출력

용량 산정에서 도출하는 입력 기본값은 [`docs/capacity.md`](../../docs/capacity.md)에서 정하며, 이 문서에는 적지 않습니다.

### 입력

| 이름 | 설명 |
|---|---|
| `name` | 리소스 이름 접두사 |
| `vpc_id` | ALB와 서비스를 배치할 VPC ID |
| `public_subnet_ids` | ALB용 공용 서브넷 ID 목록 |
| `private_subnet_ids` | ECS 태스크용 사설 서브넷 ID 목록 |
| `alb_security_group_id` | ALB 보안 그룹 ID |
| `service_security_group_id` | ECS 서비스 보안 그룹 ID |
| `container_image` | 샘플 앱 컨테이너 이미지 |
| `container_port` | 샘플 앱 컨테이너 포트(`modules/network`의 값과 같아야 함) |
| `certificate_arn` | HTTPS 리스너용 ACM 인증서 ARN(ALB와 같은 리전) |
| `desired_count` | ECS 서비스 희망 태스크 수 |
| `min_capacity` | Auto Scaling 최소 태스크 수 |
| `max_capacity` | Auto Scaling 최대 태스크 수 |
| `cpu` | Fargate 태스크 CPU |
| `memory` | Fargate 태스크 메모리 |
| `target_requests_per_task` | Auto Scaling 목표 태스크당 ALB 분당 요청 수 |
| `health_check_path` | 대상 그룹 상태 확인 경로(기본값 `/`) |
| `log_retention_days` | CloudWatch Logs 보존 일수(기본값 30, 운영 가정) |
| `tags` | 공통 태그 |

### 출력

| 이름 | 설명 |
|---|---|
| `alb_dns_name` | ALB DNS 이름 |
| `alb_zone_id` | ALB 호스팅 영역 ID |
| `cluster_name` | ECS 클러스터 이름 |
| `service_name` | ECS 서비스 이름 |
| `target_group_arn` | ALB 대상 그룹 ARN |
| `task_role_name` | 데이터 저장소 모듈이 권한을 부여할 ECS 태스크 역할 이름 |

## 관련 문서

- [용어집](../../GLOSSARY.md)
- [용량 산정](../../docs/capacity.md)
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
