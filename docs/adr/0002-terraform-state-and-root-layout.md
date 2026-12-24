# 0002. Terraform 상태 백엔드와 루트 분할

## 상태

승인됨(Accepted)

## 맥락

초기 계획은 백엔드 없는 로컬 상태를 전제로 했습니다. 그러나 루트를 `bootstrap/`, `envs/global`, 리전별 `envs/<region>`으로 나누면 여러 루트가 같은 상태를 공유하거나 서로의 출력을 참조해야 하므로, 로컬 상태 파일만으로는 협업과 재현이 어렵습니다.

`bootstrap/`은 상태 버킷 자체를 만들어야 하므로 자기 상태를 원격에 둘 수 없습니다.

## 결정

- 원격 상태는 S3 백엔드를 사용합니다.
- Terraform 코드에는 `backend "s3" {}` 부분 설정만 두고, 버킷·키·리전 등 실제 값은 `*.s3.tfbackend.example`에 예시로 둡니다. 실제 파일(`*.tfbackend`)은 `.gitignore` 대상입니다.
- 상태 잠금은 `use_lockfile = true`로 설정합니다.
- `bootstrap/` 루트는 local state를 사용하며 상태 버킷을 정의합니다.
- CI는 오프라인 검증만 수행합니다. `fmt`, `init -backend=false` 후 `validate`, TFLint, Checkov까지가 검증 기준이며 `AGENTS.md`와 `README.md` 및 `.github/workflows/ci.yml`과 같습니다.
- 루트는 `envs/global`과 리전 루트 3개(`envs/us-east-1`, `envs/eu-west-1`, `envs/ap-northeast-2`)로 나눕니다.
- 리전 루트는 `envs/global`의 출력을 `terraform_remote_state`로 참조합니다.

## 결과

- 상태 파일과 잠금 정보가 저장소 밖 S3에 보관되어 루트 간 상태 공유가 가능합니다.
- 백엔드 값이 코드에 하드코딩되지 않아 계정·리전별로 같은 코드를 재사용할 수 있습니다.
- `bootstrap/` 상태는 로컬에 남으므로 백업과 보관 위치를 별도로 관리해야 합니다.
- CI는 원격 상태 없이 오프라인 검증(`fmt`, `init -backend=false`와 `validate`, TFLint, Checkov)만 수행합니다.

## 대안

- 로컬 상태만 사용(원래 계획): 설정은 단순하지만 루트 간 출력 참조와 팀 협업이 어렵고 상태 파일 분실 위험이 큽니다.
- 백엔드 값을 코드에 직접 작성: 초기화는 간단하지만 계정·리전별 값이 커밋에 섞이고 공개 저장소에 식별 정보가 노출될 수 있습니다.
- Terraform Cloud 등 외부 상태 관리: 기능은 충분하지만 외부 계정 의존이 생겨 학습 범위를 넘습니다.
