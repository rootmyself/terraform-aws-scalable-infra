variable "name" {
  description = "리소스 이름 접두사. replication group id가 \"<name>-cache\"이므로 40자 제한에 맞게 34자 이하의 소문자·숫자·하이픈만 허용하고 첫 글자는 영문 소문자, 끝 글자는 영문 소문자·숫자여야 하며 연속 하이픈을 쓸 수 없다"
  type        = string
  validation {
    condition     = length(var.name) >= 1 && length(var.name) <= 34 && can(regex("^[a-z]([a-z0-9-]*[a-z0-9])?$", var.name)) && !strcontains(var.name, "--")
    error_message = "name은 1~34자의 소문자·숫자·하이픈이어야 하며 첫 글자는 영문 소문자, 끝 글자는 영문 소문자 또는 숫자여야 하고 연속 하이픈을 포함할 수 없습니다."
  }
}

variable "subnet_ids" {
  description = "캐시 노드를 배치할 서브넷 ID 목록. docs/capacity.md의 3개 가용 영역 가정에 맞춰 3개 이상을 받으며 각 서브넷은 서로 다른 가용 영역에 있어야 한다. 이 모듈은 ID가 서로 다른지만 검사하고 modules/network의 private_subnet_ids 출력이 이 조건을 만족한다"
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) >= 3 && length(distinct(var.subnet_ids)) == length(var.subnet_ids)
    error_message = "subnet_ids는 서로 다른 서브넷 3개 이상이어야 합니다."
  }
}

variable "security_group_ids" {
  description = "캐시에 연결할 보안 그룹 ID 목록. 보안 그룹은 modules/network가 만들고 이 모듈은 연결만 한다"
  type        = list(string)
  validation {
    condition     = length(var.security_group_ids) >= 1 && length(distinct(var.security_group_ids)) == length(var.security_group_ids)
    error_message = "security_group_ids는 서로 다른 보안 그룹 1개 이상이어야 합니다."
  }
}

variable "node_type" {
  description = "캐시 노드 타입. 기본값 cache.r7g.2xlarge는 docs/capacity.md의 \"ElastiCache Redis\" 절에서 도출한다"
  type        = string
  default     = "cache.r7g.2xlarge"
}

variable "replica_count" {
  description = "읽기 복제본 수. 기본값 2는 docs/capacity.md의 \"ElastiCache Redis\" 절에서 도출한다. cluster mode disabled 복제본은 0~5개까지 둘 수 있으나 Multi-AZ와 자동 장애 조치를 쓰려면 1개 이상이어야 한다"
  type        = number
  default     = 2
  validation {
    condition     = var.replica_count >= 1 && var.replica_count <= 5 && floor(var.replica_count) == var.replica_count
    error_message = "replica_count는 1에서 5 사이의 정수여야 합니다."
  }
}

variable "port" {
  description = "ElastiCache Redis 포트(1-65535). modules/network의 redis_port와 같은 값이어야 한다. 용량 산정 값이 아니라 Redis 표준 포트라서 기본값 6379를 둔다"
  type        = number
  default     = 6379
  validation {
    condition     = var.port >= 1 && var.port <= 65535 && floor(var.port) == var.port
    error_message = "port는 1에서 65535 사이의 정수여야 합니다."
  }
}

variable "tags" {
  description = "모든 리소스에 병합할 공통 태그"
  type        = map(string)
  default     = {}
}
