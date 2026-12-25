# 용량 산정

이 문서는 변수 기본값의 근거가 되는 용량 계산을 기록합니다. 각 수치는 다음 표기로 구분합니다.

- **[가정]**: 측정값이 아니라 부하 시험으로 보정할 입력값입니다.
- **[계산]**: 가정과 AWS 사실에서 계산한 결과입니다. 식에 숫자를 대입해 두었으므로 다시 계산할 수 있습니다.
- **[AWS]**: AWS 공식 문서에서 확인한 사실입니다. 항목마다 출처 URL을 적습니다. 확인하지 못한 항목은 "확인 필요"로 표시합니다.

단위는 별도 표기가 없으면 `1 KB = 1,000 B`, `1 GB = 10^9 B`, `1 Gbps = 10^9 bit/s`로 계산합니다. AWS 문서가 GiB·MiB로 표기한 스펙은 그대로 옮깁니다.

## 가정

| 항목 | 값 | 비고 |
|---|---|---|
| 목표 동시 활성 세션 | 1,000,000 | [가정] |
| 활성 세션당 요청 빈도 | 세션당 30초에 1회 | [가정] |
| 읽기·쓰기 비율 | 읽기 90%, 쓰기 10% | [가정] |
| 피크 계수 | 3 | [가정] |
| 사용자 지역 분포 | 데이터 없음. 3개 리전에 균등 분배로 가정 | [가정] |
| 캐시 히트율 | 90% | [가정] |
| 캐시 이후 저장소 분할 | DynamoDB `feed` 80%, Aurora 20% (읽기·쓰기 동일) | [가정] |
| 세션 항목 크기 | 1 KB | [가정] |
| 피드 페이지 크기 | 5 KB | [가정] |
| 피드 글 크기 | 1 KB, 팬아웃 없음(글 1건 = 쓰기 1건) | [가정] |
| 세션 마지막 접근 갱신 | 세션당 5분에 1회, 30초 요청 빈도와 별개인 배경 쓰기 | [가정] |
| 캐시 오버헤드 | 데이터 크기의 1.5배 | [가정] |
| 요청 처리량 정의 | 리전 ALB에 도달하는 요청. CloudFront 캐시 히트는 제외 | [가정] |

모든 가정은 측정값이 아니며 부하 시험으로 보정합니다.

## 리전별 분배

대상 리전은 `us-east-1`, `eu-west-1`, `ap-northeast-2` 3개입니다(ADR-0001). 실제 사용자 지역 분포 데이터는 없으므로 [가정] 세 리전에 균등 분배하고, 리전 장애 여유로 한 리전이 빠졌을 때 남은 두 리전이 각각 500,000 활성 세션을 처리하도록 잡습니다.

| 상황 | 리전당 활성 세션 |
|---|---|
| 정상 | 약 333,333 |
| 1개 리전 장애 | 500,000 |

- [계산] 정상: 1,000,000 ÷ 3 = 333,333.3 → 약 333,333.
- [계산] 장애 시: 333,333 ÷ 2 = 166,667을 남은 리전의 333,333에 더해 500,000. 남은 두 리전 합계는 1,000,000.

세션 분배가 균등하므로 세션 비중만으로는 Aurora 쓰기 리전(ADR-0003)을 정할 수 없습니다.

## 요청 처리량 (RPS)

[가정] 활성 세션당 30초에 1회 요청하고, 읽기 90%·쓰기 10%이며, 평균에 피크 계수 3을 곱합니다. RPS는 리전 ALB에 도달하는 요청 수입니다.

| 구분 | 활성 세션 | 평균 RPS | 피크 RPS | 피크 읽기·쓰기 |
|---|---|---|---|---|
| 전역 | 1,000,000 | 33,333 | 100,000 | 읽기 90,000/s, 쓰기 10,000/s |
| 리전 정상 | 333,333 | 11,111 | 33,333 | 읽기 30,000/s, 쓰기 3,333/s |
| 리전 장애 시 생존 리전 | 500,000 | 16,667 | 50,000 | 읽기 45,000/s, 쓰기 5,000/s |

- [계산] 전역 평균: 1,000,000 ÷ 30 = 33,333.3 → 33,333. 피크: 1,000,000 ÷ 30 × 3 = 100,000. 피크 쓰기: 100,000 × 0.1 = 10,000/s.
- [계산] 리전 정상 평균: 333,333 ÷ 30 = 11,111.1 → 11,111. 피크: 333,333 ÷ 30 × 3 = 33,333.3 → 33,333.
- [계산] 장애 시 생존 리전 평균: 500,000 ÷ 30 = 16,666.7 → 16,667. 피크: 500,000 ÷ 30 × 3 = 50,000.
- [계산] 장애 시 생존 리전 피크 읽기: 50,000 × 0.9 = 45,000/s. 쓰기: 50,000 × 0.1 = 5,000/s.

## ECS 태스크 수

[가정] 태스크 1개는 1 vCPU / 2 GB이며 포화 시 500 RPS를 처리합니다. Auto Scaling 목표 이용률을 포화 처리량의 60%로 잡아 태스크당 300 RPS를 기준 처리량으로 씁니다.

- [AWS] Fargate 태스크는 `cpu 1024`(1 vCPU)와 `memory 2048`(2048 MiB, 2 GB) 조합을 지원합니다. 출처: <https://docs.aws.amazon.com/AmazonECS/latest/developerguide/task_definition_parameters.html>

| 변수 | 기본값 | 근거 |
|---|---|---|
| `desired_count` | 114 | 33,333 ÷ 300 = 111.1 → 3의 배수로 올림 |
| `min_capacity` | 57 | 16,667 ÷ 300 = 55.6 → 3의 배수로 올림 |
| `max_capacity` | 201 | 50,000 ÷ 300 × 1.2 = 200 → 3의 배수로 올림 |
| `cpu` | 1024 | Fargate 1 vCPU(1024 CPU 단위) |
| `memory` | 2048 | Fargate 2 GB(2048 MiB), `cpu 1024`와 유효한 조합 |

- [계산] 기준 처리량: 500 × 0.6 = 300 RPS/태스크. Auto Scaling 목표 이용률은 60%입니다.
- [계산] `min_capacity`: 16,667 ÷ 300 = 55.6 → 56개 → 가용 영역 3개 배수로 57개. 리전 장애 시 평균 부하를 60% 목표에서 받는 최소값입니다.
- [계산] `desired_count`: 33,333 ÷ 300 = 111.1 → 112개 → 3개 배수로 114개. 정상 피크를 60% 목표에서 받습니다.
- [계산] `max_capacity`: 50,000 ÷ 300 = 166.7개. 목표에 닿기 전에 확장할 여유로 1.2를 곱해 200개, 3개 배수로 201개.
- [계산] 114개가 갑자기 50,000 RPS를 받으면 태스크당 50,000 ÷ 114 = 438.6 RPS로 포화 500 RPS의 87.7%(약 88%)입니다. 포화 전이라 태스크가 버티는 동안 Auto Scaling이 60% 목표로 확장합니다. 정상 피크 33,333 RPS에서는 태스크당 292.4 RPS(58.5%)입니다.
- [계산] 약점: `min_capacity` 57개에서 피크 장애 조치가 오면 포화 한도가 57 × 500 = 28,500 RPS, 60% 목표 한도가 57 × 300 = 17,100 RPS라서 50,000 RPS를 바로 받지 못합니다. 장애 조치 직후 확장이 끝날 때까지 지연·오류가 날 수 있습니다.
- [계산] 사설 서브넷: `max_capacity` 201개가 한 가용 영역 장애 시 두 가용 영역에 나뉘므로 201 ÷ 2 = 100.5 → 가용 영역당 101개 IP가 필요합니다. 태스크가 3개 가용 영역에 균등 배포되고 태스크마다 IP 1개를 쓰는 것을 [가정]으로 둡니다.

## ElastiCache Redis

[가정] 캐시에는 리전 장애 시 생존 리전이 맡는 500,000 세션의 세션 항목(1 KB)과 피드 페이지(5 KB)를 담습니다. 항목 외 오버헤드는 1.5배, 캐시 히트율은 90%입니다. 클러스터 모드는 `modules/cache`가 primary·reader 엔드포인트를 두는 비활성화(cluster mode disabled)로 하고, 노드 3개(primary 1 + replica 2, 가용 영역별 1개)를 둡니다.

- [AWS] cluster mode disabled 클러스터는 읽기 복제본을 0~5개 둘 수 있고, 복제본이 최소 1개면 Multi-AZ를 지원합니다. primary 엔드포인트는 쓰기에 쓰고, reader 엔드포인트는 읽기 복제본에 연결을 분산합니다. 출처: <https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/Replication.Redis-RedisCluster.html>, <https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/Endpoints.html>
- [AWS] `reserved-memory-percent` 기본값은 25%이며 줄이지 말라고 권고합니다. `maxmemory`는 광고 메모리에서 예약분을 뺀 값입니다. 출처: <https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/redis-memory-management.html>
- [AWS] Redis OSS 노드 스펙: `cache.r7g.large`는 13.07 GiB, 기준 대역폭 0.937 Gbps, `cache.r7g.xlarge`는 26.32 GiB, 기준 대역폭 1.876 Gbps, `cache.r7g.2xlarge`는 52.82 GiB, 기준 대역폭 3.75 Gbps입니다(버스트는 각각 12.5 Gbps, 12.5 Gbps, 15 Gbps이며 최선 노력이라 기준값으로 쓰지 않습니다). 출처: <https://docs.aws.amazon.com/AmazonElastiCache/latest/dg/CacheNodes.SupportedTypes.html>

**메모리**

- [계산] 데이터: 500,000 × (1 KB + 5 KB) = 3,000,000 KB = 3 GB.
- [계산] 오버헤드 1.5배: 3 GB × 1.5 = 4.5 GB.
- [계산] 예약 메모리 25% 제외: 4.5 GB ÷ 0.75 = 6 GB.

**대역폭**

[가정] 피크 읽기 45,000/s는 모두 5 KB 피드 페이지 조회이고 히트율 90%로 40,500회가 캐시에서 처리됩니다. 세션 조회는 모든 요청 50,000/s마다 1 KB를 읽습니다. cluster mode disabled 클러스터가 primary 1 + replica 2일 때 replica 1개가 빠지거나 primary가 빠져 replica 1개가 primary로 승격되면, reader 엔드포인트는 읽기 복제본에만 연결을 분산하므로 읽기를 처리할 replica가 1개만 남습니다.

[가정] 장애 조치 피크에서 생존 replica 1대가 받는 명령률은 세션 조회 50,000/s + 피드 조회 45,000/s = 95,000 reads/s입니다. 노드당 명령 처리량은 AWS 문서에서 확인하지 않았으므로 부하 시험으로 확인해야 합니다.

- [계산] 정상(리전 정상, replica 2대가 읽기를 나눔): 노드 1개당 읽기 (45,000 × 0.9 × 5 KB + 50,000 × 1 KB) × 8 ÷ 2 = (202,500 + 50,000) KB/s × 8 ÷ 2 = 1,010,000 kbit/s = 1.01 Gbps. 여기에 복제 트래픽 0.26 Gbps가 노드마다 들어와 노드당 1.01 + 0.26 = 1.27 Gbps입니다.
- [계산] 복제 트래픽: 미스 시 채우기(피드 45,000 × 0.1 × 5 KB = 22,500 KB/s, 세션 50,000 × 0.1 × 1 KB = 5,000 KB/s)와 쓰기 무효화(5,000 × 1 KB = 5,000 KB/s)를 합한 32,500 KB/s × 8 = 260,000 kbit/s = 0.26 Gbps입니다. replica가 받는 복제 트래픽은 읽기 분담과 무관하게 전체가 들어옵니다.
- [계산] 장애 시(생존 replica 1대가 모든 읽기 처리): 읽기 (45,000 × 0.9 × 5 KB + 50,000 × 1 KB) × 8 = 252,500 KB/s × 8 = 2,020,000 kbit/s = 2.02 Gbps. 여기에 복제 트래픽 32,500 KB/s × 8 = 0.26 Gbps를 더하면 (252,500 + 32,500) KB/s × 8 = 2,280,000 kbit/s = 2.28 Gbps입니다.
- [계산] 비교: 메모리만 보면 `cache.r7g.large`의 25% 예약 후 약 9.8 GiB로 6 GB(약 5.59 GiB)를 수용하지만, 기준 대역폭이 `cache.r7g.large` 0.937 Gbps, `cache.r7g.xlarge` 1.876 Gbps로 장애 시 2.28 Gbps에 못 미칩니다. `cache.r7g.2xlarge`는 52.82 GiB(25% 예약 후 약 39.6 GiB)와 기준 대역폭 3.75 Gbps로 2.28 Gbps(정상 1.27 Gbps)를 충족합니다. 따라서 메모리가 아니라 대역폭이 노드 타입을 결정합니다.

| 변수 | 기본값 | 근거 |
|---|---|---|
| `node_type` | `cache.r7g.2xlarge` | 정상 노드당 1.27 Gbps, 장애 시 생존 replica 1대가 2.28 Gbps. `cache.r7g.large` 0.937 Gbps, `cache.r7g.xlarge` 1.876 Gbps로는 부족하고 `cache.r7g.2xlarge` 3.75 Gbps 안에 듦 |
| `replica_count` | 2 | primary 1 + replica 2로 가용 영역별 1개. 노드 1개 장애 시 남는 replica 1대가 모든 읽기를 처리 |

## Aurora

[가정] 캐시 미스 후 저장소 읽기 중 20%를 Aurora가, 80%를 DynamoDB `feed`가 처리합니다. 쓰기 중 20%가 Aurora 트랜잭션입니다. Aurora 쓰기 1트랜잭션은 SQL 문 4개, 쓰기 인스턴스 1대의 포화 처리량은 vCPU당 SQL 문 1,000개/s, 목표 이용률은 60%입니다. 읽기 1회는 쿼리 3개입니다.

- [AWS] Aurora MySQL `db.r7g.4xlarge`의 `max_connections` 기본값은 4,000입니다. 출처: <https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraMySQL.Managing.Performance.html>
- [AWS] Aurora PostgreSQL의 `max_connections` 기본값은 `LEAST({DBInstanceClassMemory/9531392},5000)`입니다. 출처: <https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/AuroraPostgreSQL.Managing.html>, <https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/USER_ParamValuesRef.html>
- [AWS] `db.r7g.4xlarge`는 16 vCPU, 128 GiB이고 Aurora MySQL·PostgreSQL 모두 지원합니다. 출처: <https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/Concepts.DBInstanceClass.Summary.html>, <https://docs.aws.amazon.com/AmazonRDS/latest/AuroraUserGuide/Concepts.DBInstanceClass.SupportAurora.html>
- [계산] PostgreSQL 기본값: 128 GiB = 137,438,953,472 B를 그대로 대입해도 137,438,953,472 ÷ 9,531,392 = 14,419.6 → 상한 5,000에 걸립니다. 실제 `DBInstanceClassMemory`는 OS·관리 프로세스용을 뺀 값이라 더 작지만 같은 상한이므로 기본값은 5,000입니다. 엔진(MySQL/PostgreSQL) 선택은 아직 정하지 않았습니다.

**쓰기·읽기 처리량**

- [계산] 전역 피크 쓰기: 10,000/s × 0.2 = 2,000 트랜잭션/s. Aurora 쓰기 리전의 쓰기 인스턴스 1대가 받습니다.
- [계산] 쓰기 SQL 문: 2,000 × 4 = 8,000 문/s. 60% 목표에서 vCPU당 1,000 × 0.6 = 600 문/s → 8,000 ÷ 600 = 13.3 vCPU → 16 vCPU → `db.r7g.4xlarge`.
- [계산] 장애 시 생존 리전 읽기: 45,000/s × 0.1 = 4,500/s. Aurora 몫 20% = 900/s → SQL 문 900 × 3 = 2,700 문/s → 2,700 ÷ 600 = 4.5 vCPU.
- 읽기 인스턴스는 4.5 vCPU면 되지만 [가정] 읽기 인스턴스나 읽기 리전을 쓰기 인스턴스로 승격할 수 있도록 쓰기와 같은 `db.r7g.4xlarge`를 씁니다. 리전마다 2대를 서로 다른 가용 영역에 둡니다(쓰기 리전 1 writer + 1 reader, 읽기 리전 2 reader).

**커넥션**

[가정] 태스크 1개는 쓰기 커넥션 5개와 읽기 커넥션 5개를 유지합니다.

- [계산] 쓰기 인스턴스 최악: 3개 리전 × 201 태스크 × 5 = 3,015개. 리전 1개 장애 시 2개 리전 × 201 × 5 = 2,010개.
- [계산] 리전별 읽기 인스턴스: 201 태스크 × 5 = 1,005개(태스크가 읽기 인스턴스 1대에 모두 붙는 최악).

| 기본 `max_connections` | 값 | 쓰기 최악 3,015 대비 | 읽기 1,005 대비 |
|---|---|---|---|
| Aurora MySQL `db.r7g.4xlarge` | 4,000 | 여유 985 | 여유 2,995 |
| Aurora PostgreSQL `db.r7g.4xlarge` | 5,000 | 여유 1,985 | 여유 3,995 |

두 기본값 모두 쓰기 최악 3,015개와 읽기 1,005개를 수용합니다. MySQL 기본값은 여유가 985개로 크지 않습니다. 이 수치는 RDS Proxy 도입 여부 판단의 입력이며 결정은 ADR-0004에서 합니다. ADR-0003 관점에서는 세션 분배가 균등하므로 세션 비중만으로 쓰기 리전을 고를 수 없습니다.

| 변수 | 기본값 | 근거 |
|---|---|---|
| `instance_class` | `db.r7g.4xlarge` | 8,000 문/s ÷ 600 문/s = 13.3 vCPU → 16 vCPU. 읽기 4.5 vCPU도 수용, writer 승격을 위해 같은 클래스 유지 |
| `instance_count` | 2 | 리전별 2대를 서로 다른 가용 영역에 배치(쓰기 리전 1 writer + 1 reader, 읽기 리전 2 reader) |

## DynamoDB

[가정] 캐시 미스 후 저장소 읽기 중 80%를 `feed`가, 20%를 Aurora가 처리합니다. 쓰기 중 80%가 `feed` 쓰기입니다. 세션 항목 1 KB, 피드 글 1 KB, 피드 페이지 조회는 5 KB Query 1건이며 모두 최종 일관성 읽기입니다. 팬아웃(글 1건을 여러 사용자에게 복사)은 하지 않습니다. 세션 마지막 접근 시각 갱신은 세션당 5분에 1회로, 30초당 1회 요청률과 별개인 배경 쓰기입니다.

- [AWS] 1 RCU는 4 KB 이하 항목의 강력 일관성 읽기 1회/s 또는 최종 일관성 읽기 2회/s이고, 1 WCU는 1 KB 이하 항목 쓰기 1회/s입니다. 출처: <https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/ProvisionedThroughput.html>
- [AWS] 기본 테이블당 처리량 상한은 온디맨드 40,000 RRU/s·40,000 WRU/s, 프로비저닝 40,000 RCU/s·40,000 WCU/s입니다. Global Table도 테이블당 상한이 같고, 테이블 수준 쓰기 상한은 replica 리전마다 같아야 합니다. 출처: <https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/ServiceQuotas.html>
- [AWS] 파티션 하나는 최대 3,000 RCU/s, 1,000 WCU/s를 제공합니다. 출처: <https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/bp-partition-key-design.html>
- [AWS] Global Table은 쓰기를 모든 리전에 복제하며 복제 쓰기는 replica 리전마다 rWCU·rWRU로 청구됩니다. 프로비저닝 모드에서는 복제 쓰기도 쓰기 용량을 소모하고, 쓰기 용량과 쓰기 Auto Scaling 설정은 replica 간 동기화되며 읽기 용량은 replica별로 다르게 둘 수 있습니다. 출처: <https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/global-tables-billing.html>, <https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/V2globaltables_HowItWorks.html>
- [AWS] DynamoDB Auto Scaling은 목표 이용률 70%를 권장하고, 이용률이 목표를 2분 연속 넘으면 확장합니다. 출처: <https://docs.aws.amazon.com/amazondynamodb/latest/developerguide/ProvisionedThroughput.html>
- [확인 필요] Global Table 프로비저닝 모드에서 쓰기 Auto Scaling 활성화가 필수인지는 참고한 문서에서 확인하지 못했습니다. 쓰기 용량과 쓰기 Auto Scaling 설정이 동기화된다는 제약만 확인했습니다.

**sessions 테이블**

- [계산] 읽기(리전별): 리전 장애 시 50,000 요청/s × 캐시 미스 0.1 = 5,000 읽기/s. 1 KB 최종 일관성 읽기는 0.5 RCU → 5,000 × 0.5 = 2,500 RCU.
- [계산] 쓰기(리전별): 전역 활성 세션 1,000,000 ÷ 300초 = 3,333.3 쓰기/s. 30초당 1회 요청률과 별개인 배경 갱신입니다. Global Table이 모든 리전에 복제하므로 각 리전 replica가 3,333 쓰기를 받습니다 → 3,333 WCU.
- [계산] 70% 목표: 읽기 2,500 ÷ 0.7 = 3,571.4 → 3,572. 쓰기 3,333.3 ÷ 0.7 = 4,761.9 → 4,762.

**feed 테이블**

- [계산] 읽기(리전별): 리전 장애 시 캐시 미스 45,000 × 0.1 = 4,500/s, 80% = 3,600/s. 5 KB Query는 4 KB 블록 2개이므로 최종 일관성 읽기 0.5 RCU × 2 = 1 RCU → 3,600 RCU.
- [계산] 쓰기(리전별): 전역 피크 쓰기 10,000/s × 0.8 = 8,000/s. 1 KB 항목 1 WCU이며 모든 리전에 복제하므로 각 리전 replica가 8,000 WCU를 받습니다.
- [계산] 70% 목표: 읽기 3,600 ÷ 0.7 = 5,142.9 → 5,143. 쓰기 8,000 ÷ 0.7 = 11,428.6 → 11,429.

**파티션 키와 파티션 한도**

- `sessions_hash_key = session_id`: 세션 ID의 카디널리티가 높아 요청이 파티션에 균등하게 분산되므로 파티션 한도 3,000 RCU/s·1,000 WCU/s에 쏠리지 않습니다.
- `feed_hash_key = user_id`: 피드 소유자별로 파티션을 나눕니다. 한 사용자의 피드 읽기·쓰기는 파티션 한도 3,000 RCU/s·1,000 WCU/s보다 훨씬 작다고 [가정]합니다. 전역 피크 쓰기 8,000 WCU/s는 여러 `user_id`에 나뉘어 분산됩니다. 한 사용자에게 부하가 몰리면 그 파티션만 스로틀될 수 있습니다.
- 팬아웃을 채택하면 글 1건이 수신자 수만큼 쓰기가 되어 WCU에 수신자 수를 곱한 값이 필요합니다. 이 문서의 계산은 팬아웃 없음(글 1건 = 쓰기 1건) 기준입니다.
- 기본 처리량 모드는 `PAY_PER_REQUEST`이며, 아래 네 용량은 PROVISIONED로 전환할 때 비교 기준으로 쓰는 값입니다. 네 값 모두 기본 테이블당 상한 40,000 RCU/s·40,000 WCU/s 안에 있습니다. Global Table 프로비저닝 모드에서는 쓰기 용량이 replica 간 동기화되므로 두 쓰기 용량은 세 리전에 같은 값으로 적용됩니다.

| 변수 | 기본값 | 근거 |
|---|---|---|
| `billing_mode` | `PAY_PER_REQUEST` | 기본 운영 모드. 위 네 용량은 PROVISIONED 전환 비교값 |
| `sessions_hash_key` | `session_id` | 세션 ID로 카디널리티가 높아 파티션 균등 분산 |
| `feed_hash_key` | `user_id` | 피드 소유자별 파티션, 한 사용자 부하가 파티션 한도 미만 |
| `sessions_read_capacity` | 3572 | 2,500 RCU ÷ 0.7 |
| `sessions_write_capacity` | 4762 | 3,333 WCU ÷ 0.7 |
| `feed_read_capacity` | 5143 | 3,600 RCU ÷ 0.7 |
| `feed_write_capacity` | 11429 | 8,000 WCU ÷ 0.7 |
