# modules/edge

## 상태

미구현. 이 문서는 계획만 기록하며 Terraform 코드(`.tf`)는 아직 없습니다.

## 책임

- 만드는 것: CloudFront 배포와 WAF 웹 ACL 연결.
- 만들지 않는 것: Route53 지연시간 기반 라우팅과 사용자 도메인 레코드는 이 모듈이 아니라 `envs/global` 루트가 담당합니다. 리전 ALB·ECS·데이터 저장소도 만들지 않습니다.

## 사용 루트

`envs/global`

## 계획된 입력·출력

수치 기본값이 필요한 입력은 [`docs/capacity.md`](../../docs/capacity.md)에서 도출해 정할 예정이며, 이 문서에는 기본값을 적지 않습니다.

### 입력 (예정)

| 이름 | 설명 |
|---|---|
| `domain_name` | 사용자 도메인 이름 |
| `origin_domain_name` | 각 리전 ALB를 가리키는 지연시간 기반 오리진 DNS 이름 |
| `aliases` | CloudFront 배포에 연결할 대체 도메인 이름 목록 |
| `acm_certificate_arn` | CloudFront에 연결할 ACM 인증서 ARN |
| `waf_name` | WAF 웹 ACL 이름 접두사 |
| `tags` | 공통 태그 |

### 출력 (예정)

| 이름 | 설명 |
|---|---|
| `distribution_id` | CloudFront 배포 ID |
| `distribution_domain_name` | CloudFront 배포 도메인 이름 |
| `waf_web_acl_arn` | WAF 웹 ACL ARN |

## 관련 문서

- [용어집](../../GLOSSARY.md)
- [용량 산정](../../docs/capacity.md)
- [ADR 0001. 기준 시스템과 목표 아키텍처](../../docs/adr/0001-baseline-and-target-architecture.md)
- [ADR 0002. Terraform 상태 백엔드와 루트 분할](../../docs/adr/0002-terraform-state-and-root-layout.md)
