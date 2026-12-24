# 0001. 기준 시스템과 목표 아키텍처

## 상태

승인됨(Accepted)

## 맥락

기존 서비스는 단일 EC2 인스턴스 1대와 RDS 인스턴스 1대로 운영됩니다. 이를 전 세계 100만 동시 활성 세션 규모로 확장하는 아키텍처를 Terraform으로 설계합니다.

이 저장소는 학습·장난감 프로젝트이며 설계 검토용입니다. 실제 환경에 `terraform apply`를 실행하지 않습니다. 공개 저장소이므로 실제 서비스명은 쓰지 않고 "기존 서비스"로만 부릅니다.

## 결정

기준 시스템은 기존 서비스(EC2 1 + RDS 1)로 둡니다.

목표 설계는 다음과 같습니다.

- 컴퓨트·진입점: ECS Fargate + ALB + Auto Scaling
- 리전: `us-east-1`, `eu-west-1`, `ap-northeast-2` (각 리전 Multi-AZ)
- 라우팅: Route53 지연시간 기반 라우팅
- 엣지: CloudFront + WAF
- 읽기: 전 리전 Active-Active
- 관계형 데이터: Aurora Global Database, 단일 쓰기 리전
- 세션·피드 데이터: DynamoDB Global Table (`sessions`, `feed`)
- 캐시: 리전별 ElastiCache Redis

트래픽 흐름:

```text
사용자 → Route53 → CloudFront + WAF → 리전 ALB → ECS → ElastiCache → Aurora/DynamoDB
```

## 결과

- 여러 리전과 관리형 서비스로 구성 요소가 늘어나 운영·비용 복잡성이 커집니다.
- 읽기는 전 리전에서 처리하고, Aurora 쓰기는 단일 쓰기 리전으로 모아 쓰기 충돌을 피합니다.
- DynamoDB Global Table은 전 리전 쓰기를 허용합니다.
- 설계 산출물은 Terraform 코드와 문서에 한정하며, 실제 배포는 하지 않습니다.

## 대안

- 기존 서비스 규모 확장(수직 확장): 변경은 작지만 전 세계 지연시간과 단일 장애점 문제가 남습니다.
- 단일 리전 Multi-AZ만 운영: 구조가 단순하지만 지역 장애와 원거리 지연시간을 해결하지 못합니다.
- 서버리스 함수 기반 재작성: 운영 부담이 줄 수 있지만 기존 서비스 구조와 차이가 커 학습 목표에서 멀어집니다.
