# AGENTS.md

## 검증과 안전
- 검증 절차는 `fmt`, `validate`, `tflint`, `checkov`까지다. CI(`.github/workflows/ci.yml`)가 검증 기준이다.
- `terraform plan`은 자격 증명이 있을 때만 선택 실행한다.
- `apply`, `destroy`, `import`, `state` 변경 명령은 로컬·CI 구분 없이 실행하지 않는다. 목표는 설계 검증이며 변경은 계획까지만 한다.

## 공개 리포 규칙
- 공개 리포지토리이므로 실제 서비스명·호스트·계정 ID·수치 등 식별 정보를 쓰지 않는다. 기준 시스템은 "기존 서비스"로만 부른다.

## 용어와 결정 기록
- 용어는 `GLOSSARY.md`의 정의를 따르고, 새 용어는 `GLOSSARY.md`에 먼저 정의한 뒤 사용한다.
- 되돌리기 어렵고 실제 대안이 있던 결정은 `docs/adr/`에 ADR로 남긴다. 형식은 `docs/adr/0000-template.md`를 따른다.

## 용량과 변수
- 변수 기본값(태스크 수, 인스턴스 크기, 커넥션 수 등)은 `docs/capacity.md`의 계산에서 도출하고, 근거가 되는 절을 변수 `description`에 적는다.

## 구조와 산출물
- `bootstrap/`은 상태 버킷용이고 local state를 쓴다. `envs/global`은 전역, `envs/<region>`은 리전 환경이다.
- `modules/`는 재사용 모듈이며 루트(`bootstrap/`, `envs/*`)에서만 조립한다. 전체 구조는 `README.md`를 따른다.
- 리전 환경은 `envs/global` 출력을 `terraform_remote_state`로 참조한다.
- backend는 `backend "s3" {}` 부분 설정과 `*.s3.tfbackend.example`를 사용한다.
- 문서와 커밋 메시지는 한국어로 쓴다.
