variable "name" {
  description = "리소스 이름 접두사"
  type        = string
}

variable "vpc_cidr" {
  description = "VPC CIDR 대역(리전마다 겹치지 않게 루트에서 지정하므로 기본값을 두지 않는다)"
  type        = string

  validation {
    condition     = can(cidrnetmask(var.vpc_cidr))
    error_message = "vpc_cidr는 유효한 IPv4 CIDR 표기여야 합니다(예: 10.0.0.0/16)."
  }
}

variable "availability_zones" {
  description = "서브넷·NAT 게이트웨이를 배치할 가용 영역 목록(용량 산정이 3개 가용 영역을 가정한다)"
  type        = list(string)

  validation {
    condition     = length(var.availability_zones) >= 3
    error_message = "availability_zones는 최소 3개의 가용 영역을 포함해야 합니다."
  }

  validation {
    condition     = length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "availability_zones에 중복된 가용 영역이 있습니다."
  }
}

variable "public_subnet_cidrs" {
  description = "공용 서브넷 CIDR 목록. availability_zones와 개수·순서를 맞추며 ALB 요구사항에 따라 /27 이상 규모(prefix 길이 27 이하)여야 한다"
  type        = list(string)

  validation {
    condition     = length(var.public_subnet_cidrs) == length(var.availability_zones)
    error_message = "public_subnet_cidrs의 개수는 availability_zones의 개수와 같아야 합니다."
  }

  validation {
    condition     = alltrue([for c in var.public_subnet_cidrs : can(cidrnetmask(c)) && can(tonumber(split("/", c)[1])) && tonumber(split("/", c)[1]) <= 27])
    error_message = "public_subnet_cidrs는 유효한 IPv4 CIDR이어야 하며 prefix 길이가 27 이하여야 합니다."
  }
}

variable "private_subnet_cidrs" {
  description = "사설 서브넷 CIDR 목록. availability_zones와 개수·순서를 맞춘다. docs/capacity.md의 \"ECS 태스크 수\" 절을 근거로 최대 201개 태스크가 2개 가용 영역에 나뉘면 AZ당 101개 IP가 필요하다. 이 모듈의 여유 가정으로 롤링 배포 때 태스크가 2배가 되면 AZ당 최대 202개 IP가 필요하며 /24의 사용 가능 IP는 251개이므로 /24 이상 규모(prefix 길이 24 이하)여야 한다"
  type        = list(string)

  validation {
    condition     = length(var.private_subnet_cidrs) == length(var.availability_zones)
    error_message = "private_subnet_cidrs의 개수는 availability_zones의 개수와 같아야 합니다."
  }

  validation {
    condition     = alltrue([for c in var.private_subnet_cidrs : can(cidrnetmask(c)) && can(tonumber(split("/", c)[1])) && tonumber(split("/", c)[1]) <= 24])
    error_message = "private_subnet_cidrs는 유효한 IPv4 CIDR이어야 하며 prefix 길이가 24 이하여야 합니다."
  }
}

variable "container_port" {
  description = "ECS 태스크 컨테이너 포트(1-65535). 아직 정해지지 않아 기본값을 두지 않는다"
  type        = number

  validation {
    condition     = var.container_port >= 1 && var.container_port <= 65535 && floor(var.container_port) == var.container_port
    error_message = "container_port는 1에서 65535 사이의 정수여야 합니다."
  }
}

variable "aurora_port" {
  description = "Aurora 데이터베이스 포트(1-65535). 엔진이 미정이라 기본값을 두지 않는다"
  type        = number

  validation {
    condition     = var.aurora_port >= 1 && var.aurora_port <= 65535 && floor(var.aurora_port) == var.aurora_port
    error_message = "aurora_port는 1에서 65535 사이의 정수여야 합니다."
  }
}

variable "redis_port" {
  description = "ElastiCache Redis 포트. 용량 산정 값이 아니라 Redis 표준 포트라서 기본값 6379를 둔다"
  type        = number
  default     = 6379

  validation {
    condition     = var.redis_port >= 1 && var.redis_port <= 65535 && floor(var.redis_port) == var.redis_port
    error_message = "redis_port는 1에서 65535 사이의 정수여야 합니다."
  }
}

variable "tags" {
  description = "모든 리소스에 병합할 공통 태그"
  type        = map(string)
  default     = {}
}
