# terraform-aws-scalable-infra

단일 인스턴스로 운영하던 "기존 서비스"를 전 세계 100만 동시 활성 세션 규모로 확장하는 멀티리전 아키텍처를 Terraform으로 설계하는 학습 프로젝트입니다.
설계 검토용 저장소이며 실제 환경에 `terraform apply`를 실행하지 않습니다.

## 아키텍처 요약

트래픽 흐름:

```text
사용자 → Route53(지연시간 기반) → CloudFront + WAF → 리전 ALB → ECS Fargate
       → ElastiCache Redis → Aurora Global DB / DynamoDB Global Table
```

- 리전: `us-east-1`, `eu-west-1`, `ap-northeast-2` (각 리전 Multi-AZ)
- 읽기: 전 리전 Active-Active
- 쓰기: Aurora는 단일 쓰기 리전, DynamoDB Global Table은 전 리전 쓰기

## 디렉터리 구조

```text
bootstrap/          # Terraform 상태 버킷 생성 (local state 사용)
envs/global/        # 전역 리소스 (Route53, WAF 등)
envs/<region>/      # 리전별 환경 (us-east-1, eu-west-1, ap-northeast-2)
modules/
  network/          # VPC, 서브넷, 보안 그룹
  ecs/              # ALB, ECS Fargate 서비스
  aurora/           # Aurora Global Database
  dynamodb/         # DynamoDB Global Table
  cache/            # ElastiCache Redis
  edge/             # CloudFront, WAF
docs/adr/           # 아키텍처 결정 기록 (ADR)
docs/capacity.md    # 용량 산정 근거
docs/diagrams/      # 아키텍처 다이어그램
```

## 현재 상태

골격·문서·CI가 준비된 초기화 단계입니다. 루트(`bootstrap/`, `envs/global`, 리전 루트 3개)와 문서(ADR, 용량 산정, 다이어그램)가 있으며, `modules/`는 `network`·`ecs`·`cache` 모듈이 구현되었고 `aurora`·`dynamodb`·`edge`는 각 모듈의 `README.md`만 있습니다. `bootstrap/`의 상태 버킷 외에는 리전 환경에서 모듈을 조립하지 않았습니다(#15).

## 로컬 검증

검증 기준은 `.github/workflows/ci.yml`이며, 로컬에서는 루트별로 다음을 실행합니다.

정적 검증은 Docker Compose로 CI와 같은 버전·명령을 그대로 실행할 수 있습니다.

```bash
docker compose run --rm tflint
docker compose run --rm checkov
```

Compose 이미지 태그, README 예시, `.github/workflows/ci.yml`의 도구 버전은 반드시 함께 올립니다(현재 tflint `v0.66.0`, checkov `3.4.16`).

```bash
(
  for root in bootstrap envs/global envs/us-east-1 envs/eu-west-1 envs/ap-northeast-2; do
    terraform -chdir="$root" init -backend=false || exit 1
    terraform -chdir="$root" validate || exit 1
  done
)
```

전체 검증은 `terraform fmt -check -recursive`, `checkov -d .`, 그리고 루트 `.tflint.hcl`을 지정한 `tflint --recursive --config "$(pwd)/.tflint.hcl"`까지 포함합니다. TFLint는 먼저 한 번 `tflint --init --config "$(pwd)/.tflint.hcl"`로 플러그인을 설치한 뒤 실행합니다.

`terraform plan`은 자격 증명이 있을 때만 선택적으로 실행하며, `apply`·`destroy` 및 상태 변경 명령은 실행하지 않습니다.

## 라이선스

MIT — [`LICENSE`](LICENSE) 참조.
