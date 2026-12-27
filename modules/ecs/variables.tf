variable "name" {
  description = "리소스 이름 접두사. ALB·대상 그룹·IAM 역할 이름 길이 제한에 맞게 28자 이하 소문자·숫자·하이픈만 허용하고 하이픈으로 시작·끝나거나 연속 하이픈을 쓸 수 없다"
  type        = string
  validation {
    condition     = length(var.name) >= 1 && length(var.name) <= 28 && can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?$", var.name)) && !strcontains(var.name, "--")
    error_message = "name은 1~28자의 소문자·숫자·하이픈이어야 하며 하이픈으로 시작·끝나거나 연속 하이픈을 포함할 수 없습니다."
  }
}

variable "vpc_id" {
  description = "ALB와 서비스를 배치할 VPC ID"
  type        = string
}

variable "public_subnet_ids" {
  description = "ALB용 공용 서브넷 ID 목록. docs/capacity.md의 3개 가용 영역 가정에 맞춰 3개 이상을 받으며 각 서브넷은 서로 다른 가용 영역에 있어야 한다. 이 모듈은 ID가 서로 다른지만 검사하고 modules/network의 public_subnet_ids 출력이 이 조건을 만족한다"
  type        = list(string)
  validation {
    condition     = length(var.public_subnet_ids) >= 3 && length(distinct(var.public_subnet_ids)) == length(var.public_subnet_ids)
    error_message = "public_subnet_ids는 서로 다른 서브넷 3개 이상이어야 합니다."
  }
}

variable "private_subnet_ids" {
  description = "ECS 태스크용 사설 서브넷 ID 목록. docs/capacity.md의 3개 가용 영역 가정에 맞춰 3개 이상을 받으며 각 서브넷은 서로 다른 가용 영역에 있어야 한다. 이 모듈은 ID가 서로 다른지만 검사하고 modules/network의 private_subnet_ids 출력이 이 조건을 만족한다"
  type        = list(string)
  validation {
    condition     = length(var.private_subnet_ids) >= 3 && length(distinct(var.private_subnet_ids)) == length(var.private_subnet_ids)
    error_message = "private_subnet_ids는 서로 다른 서브넷 3개 이상이어야 합니다."
  }
}

variable "alb_security_group_id" {
  description = "ALB 보안 그룹 ID"
  type        = string
}

variable "service_security_group_id" {
  description = "ECS 서비스 보안 그룹 ID"
  type        = string
}

variable "container_image" {
  description = "샘플 앱 컨테이너 이미지. 읽기 전용 루트 파일 시스템에서 동작해야 한다. 이미지가 정해지지 않아 기본값을 두지 않는다"
  type        = string
}

variable "container_port" {
  description = "ECS 태스크 컨테이너 포트(1-65535). modules/network의 container_port와 같은 값이어야 한다. 아직 정해지지 않아 기본값을 두지 않는다"
  type        = number
  validation {
    condition     = var.container_port >= 1 && var.container_port <= 65535 && floor(var.container_port) == var.container_port
    error_message = "container_port는 1에서 65535 사이의 정수여야 합니다."
  }
}

variable "certificate_arn" {
  description = "ALB HTTPS 리스너용 ACM 인증서 ARN. ALB와 같은 리전의 인증서여야 한다. 인증서가 정해지지 않아 기본값을 두지 않는다"
  type        = string
  validation {
    condition     = can(regex("^arn:aws[a-z-]*:acm:[a-z0-9-]+:[0-9]{12}:certificate/.+$", var.certificate_arn))
    error_message = "certificate_arn은 ACM 인증서 ARN 형식이어야 합니다."
  }
}

variable "desired_count" {
  description = "ECS 서비스 희망 태스크 수. 기본값은 docs/capacity.md의 \"ECS 태스크 수\" 절 계산에서 도출한다"
  type        = number
  default     = 114
  validation {
    condition     = var.desired_count >= 1 && floor(var.desired_count) == var.desired_count && var.desired_count >= var.min_capacity && var.desired_count <= var.max_capacity
    error_message = "desired_count는 1 이상의 정수이며 min_capacity와 max_capacity 사이여야 합니다."
  }
}

variable "min_capacity" {
  description = "Auto Scaling 최소 태스크 수. 기본값은 docs/capacity.md의 \"ECS 태스크 수\" 절 계산에서 도출한다"
  type        = number
  default     = 57
  validation {
    condition     = var.min_capacity >= 1 && floor(var.min_capacity) == var.min_capacity
    error_message = "min_capacity는 1 이상의 정수여야 합니다."
  }
}

variable "max_capacity" {
  description = "Auto Scaling 최대 태스크 수. 기본값은 docs/capacity.md의 \"ECS 태스크 수\" 절 계산에서 도출한다"
  type        = number
  default     = 201
  validation {
    condition     = var.max_capacity >= 1 && floor(var.max_capacity) == var.max_capacity
    error_message = "max_capacity는 1 이상의 정수여야 합니다."
  }
}

variable "cpu" {
  description = "Fargate 태스크 CPU. 기본값 1024(1 vCPU)는 docs/capacity.md의 \"ECS 태스크 수\" 절에서 도출한다"
  type        = number
  default     = 1024
  validation {
    condition     = contains([256, 512, 1024, 2048, 4096, 8192, 16384], var.cpu)
    error_message = "cpu는 Fargate가 지원하는 값(256, 512, 1024, 2048, 4096, 8192, 16384) 중 하나여야 합니다."
  }
}

variable "memory" {
  description = "Fargate 태스크 메모리(MiB). 기본값 2048은 docs/capacity.md의 \"ECS 태스크 수\" 절에서 도출한다"
  type        = number
  default     = 2048
  validation {
    condition     = !contains([256, 512, 1024, 2048, 4096, 8192, 16384], var.cpu) || contains(lookup(local.fargate_memory, tostring(var.cpu), []), var.memory)
    error_message = "memory는 선택한 cpu에서 Fargate가 허용하는 조합이어야 합니다."
  }
}

variable "target_requests_per_task" {
  description = "Auto Scaling 목표 태스크당 ALB 요청 수. ALBRequestCountPerTarget이 분당 요청 수이므로 기본값은 300 RPS × 60초 = 18,000이며 docs/capacity.md의 \"ECS 태스크 수\" 절에서 도출한다"
  type        = number
  default     = 18000
  validation {
    condition     = var.target_requests_per_task > 0 && floor(var.target_requests_per_task) == var.target_requests_per_task
    error_message = "target_requests_per_task는 1 이상의 정수여야 합니다."
  }
}

variable "health_check_path" {
  description = "ALB 대상 그룹 HTTP 상태 확인 경로. 용량 산정 값이 아니라 운영 가정으로 기본값 \"/\"를 둔다"
  type        = string
  default     = "/"
  validation {
    condition     = startswith(var.health_check_path, "/")
    error_message = "health_check_path는 \"/\"로 시작해야 합니다."
  }
}

variable "log_retention_days" {
  description = "ECS 태스크 로그의 CloudWatch Logs 보존 일수. 용량 산정 값이 아니라 운영 가정으로 기본값 30을 두며 CloudWatch Logs가 허용하는 값만 받는다"
  type        = number
  default     = 30
  validation {
    condition     = contains([1, 3, 5, 7, 14, 30, 60, 90, 120, 150, 180, 365, 400, 545, 731, 1096, 1827, 2192, 2557, 2922, 3288, 3653], var.log_retention_days)
    error_message = "log_retention_days는 CloudWatch Logs가 허용하는 보존 일수여야 합니다."
  }
}

variable "tags" {
  description = "모든 리소스에 병합할 공통 태그"
  type        = map(string)
  default     = {}
}
