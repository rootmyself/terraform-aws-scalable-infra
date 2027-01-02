variable "name" {
  description = "리소스 이름 접두사. 전역 클러스터 ID는 \"<name>-global\", 리전 클러스터 ID는 \"<name>-<role>\", 인스턴스 ID는 \"<name>-<role>-<번호>\", 최종 스냅샷 ID는 \"<name>-<role>-final\"로 만들므로 RDS 식별자 규칙(1~63자, 영문 소문자·숫자·하이픈, 첫 글자는 영문 소문자, 끝 글자는 영문 소문자·숫자, 연속 하이픈 불가)과 접미사 길이를 함께 만족하도록 50자 이하로 제한한다"
  type        = string
  validation {
    condition     = length(var.name) >= 1 && length(var.name) <= 50 && can(regex("^[a-z]([a-z0-9-]*[a-z0-9])?$", var.name)) && !strcontains(var.name, "--")
    error_message = "name은 1~50자의 소문자·숫자·하이픈이어야 하며 첫 글자는 영문 소문자, 끝 글자는 영문 소문자 또는 숫자여야 하고 연속 하이픈을 포함할 수 없습니다."
  }
}

variable "role" {
  description = "이 리전 클러스터의 역할. writer는 전역 클러스터와 쓰기 리전 클러스터를 만들고, reader는 다른 리전에서 읽기 전용 보조 클러스터를 만든다. ADR-0003이 미결이므로 쓰기 리전을 가정하지 않고 기본값을 두지 않는다"
  type        = string
  validation {
    condition     = contains(["writer", "reader"], var.role)
    error_message = "role은 \"writer\" 또는 \"reader\"여야 합니다."
  }
}

variable "engine" {
  description = "Aurora 엔진. 엔진 선택이 아직 정해지지 않아 기본값을 두지 않는다"
  type        = string
  validation {
    condition     = contains(["aurora-mysql", "aurora-postgresql"], var.engine)
    error_message = "engine은 \"aurora-mysql\" 또는 \"aurora-postgresql\"이어야 합니다."
  }
}

variable "engine_version" {
  description = "Aurora 엔진 버전. 쓰기 리전과 읽기 리전에서 같은 값을 넘겨야 하며 기본값을 두지 않는다"
  type        = string
  validation {
    condition     = length(trimspace(var.engine_version)) > 0
    error_message = "engine_version은 비어 있을 수 없습니다."
  }
}

variable "port" {
  description = "Aurora 데이터베이스 포트(1-65535). 엔진이 미정이라 기본값을 두지 않으며 modules/network의 aurora_port와 같은 값이어야 한다"
  type        = number
  validation {
    condition     = var.port >= 1 && var.port <= 65535 && floor(var.port) == var.port
    error_message = "port는 1에서 65535 사이의 정수여야 합니다."
  }
}

variable "subnet_ids" {
  description = "Aurora 클러스터용 서브넷 ID 목록. docs/capacity.md의 가용 영역 3개 가정에 맞춰 서로 다른 서브넷 3개 이상을 받는다. 이 모듈은 ID가 서로 다른지만 검사하고 modules/network의 private_subnet_ids 출력이 조건을 만족한다"
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) >= 3 && length(distinct(var.subnet_ids)) == length(var.subnet_ids)
    error_message = "subnet_ids는 서로 다른 서브넷 3개 이상이어야 합니다."
  }
}

variable "availability_zones" {
  description = "인스턴스를 배치할 가용 영역 목록. 리전별 인스턴스를 이 목록에 인덱스 나머지 연산으로 분산하므로 서로 다른 가용 영역 2개 이상이어야 한다"
  type        = list(string)
  validation {
    condition     = length(var.availability_zones) >= 2 && length(distinct(var.availability_zones)) == length(var.availability_zones)
    error_message = "availability_zones는 서로 다른 가용 영역 2개 이상이어야 합니다."
  }
}

variable "security_group_ids" {
  description = "Aurora 클러스터에 연결할 보안 그룹 ID 목록. 보안 그룹은 modules/network가 만들고 이 모듈은 연결만 한다"
  type        = list(string)
  validation {
    condition     = length(var.security_group_ids) >= 1 && length(distinct(var.security_group_ids)) == length(var.security_group_ids)
    error_message = "security_group_ids는 서로 다른 보안 그룹 1개 이상이어야 합니다."
  }
}

variable "global_cluster_id" {
  description = "합류할 Aurora 전역 클러스터 ID. reader 역할에서는 필수이고 writer 역할에서는 전역 클러스터를 새로 만들므로 null이어야 한다"
  type        = string
  default     = null
  validation {
    condition     = (var.role == "writer" && var.global_cluster_id == null) || (var.role == "reader" && var.global_cluster_id != null && length(trimspace(var.global_cluster_id)) > 0)
    error_message = "global_cluster_id는 writer 역할에서는 null이어야 하고, reader 역할에서는 비어 있지 않은 값이어야 합니다."
  }
}

variable "source_region" {
  description = "암호화된 복제 클러스터의 원본 리전. provider 문서의 source_region 인자에 연결하며, reader 역할에서는 필수이고 writer 역할에서는 null이어야 한다"
  type        = string
  default     = null
  validation {
    condition     = (var.role == "reader" && var.source_region != null && length(trimspace(var.source_region)) > 0) || (var.role == "writer" && var.source_region == null)
    error_message = "source_region은 reader 역할에서는 비어 있지 않은 값이어야 하고, writer 역할에서는 null이어야 합니다."
  }
}

variable "deletion_protection" {
  description = "전역·리전 클러스터의 삭제 보호 여부. 기본값 true이며 파괴 단계에서만 false로 바꿔 적용한다. null을 허용하지 않아 실수로 보호가 꺼지지 않게 한다"
  type        = bool
  default     = true
  nullable    = false
}

variable "final_snapshot_identifier" {
  description = "클러스터 삭제 시 남길 최종 스냅샷 식별자. null이면 \"<name>-<role>-final\"을 쓴다. DB 클러스터 스냅샷 식별자 규칙(1~63자의 영문 소문자·숫자·하이픈, 첫 글자는 영문 소문자, 끝 글자는 영문 소문자·숫자, 연속 하이픈 불가)을 따른다"
  type        = string
  default     = null
  validation {
    condition     = var.final_snapshot_identifier == null || (length(var.final_snapshot_identifier) >= 1 && length(var.final_snapshot_identifier) <= 63 && can(regex("^[a-z]([a-z0-9-]*[a-z0-9])?$", var.final_snapshot_identifier)) && !strcontains(var.final_snapshot_identifier, "--"))
    error_message = "final_snapshot_identifier는 null이거나 1~63자의 소문자·숫자·하이픈이어야 하며 첫 글자는 영문 소문자, 끝 글자는 영문 소문자 또는 숫자, 연속 하이픈은 허용되지 않습니다."
  }
}

variable "master_username" {
  description = "Aurora 마스터 사용자 이름. writer 역할에서는 필수이고 reader 역할에서는 null이어야 한다"
  type        = string
  default     = null
  validation {
    condition     = (var.role == "writer" && var.master_username != null && length(trimspace(var.master_username)) > 0) || (var.role == "reader" && var.master_username == null)
    error_message = "master_username은 writer 역할에서는 비어 있지 않은 값이어야 하고, reader 역할에서는 null이어야 합니다."
  }
}

variable "master_password_wo" {
  description = "Aurora 마스터 비밀번호 write-only 값. Aurora Global Database는 Secrets Manager 관리형 비밀번호를 지원하지 않으므로 writer 역할에서만 master_password 대신 이 값을 쓴다. reader 역할에서는 null이어야 하며 값은 출력·기록하지 않는다"
  type        = string
  default     = null
  nullable    = true
  sensitive   = true
  ephemeral   = true
  validation {
    condition     = (var.role == "writer" && var.master_password_wo != null && length(var.master_password_wo) >= 8) || (var.role == "reader" && var.master_password_wo == null)
    error_message = "master_password_wo는 writer 역할에서는 8자 이상의 값이어야 하고, reader 역할에서는 null이어야 합니다."
  }
}

variable "master_password_wo_version" {
  description = "master_password_wo의 버전 번호. 비밀번호를 바꿀 때 값을 올리며 writer 역할에서는 1 이상의 정수로 필수, reader 역할에서는 null이어야 한다"
  type        = number
  default     = null
  validation {
    condition     = (var.role == "writer" && var.master_password_wo_version != null && var.master_password_wo_version >= 1 && floor(var.master_password_wo_version) == var.master_password_wo_version) || (var.role == "reader" && var.master_password_wo_version == null)
    error_message = "master_password_wo_version은 writer 역할에서는 1 이상의 정수여야 하고, reader 역할에서는 null이어야 합니다."
  }
}

variable "kms_key_id" {
  description = "Aurora 클러스터 저장 암호화용 KMS 키 ID. writer 역할에서는 선택 사항이고, reader 역할에서는 다른 리전의 암호화된 보조 클러스터를 만들기 위해 그 리전의 키가 필수다"
  type        = string
  default     = null
  validation {
    condition     = (var.role == "writer" && (var.kms_key_id == null || length(trimspace(var.kms_key_id)) > 0)) || (var.role == "reader" && var.kms_key_id != null && length(trimspace(var.kms_key_id)) > 0)
    error_message = "kms_key_id는 writer 역할에서는 null 또는 비어 있지 않은 값이어야 하고, reader 역할에서는 비어 있지 않은 값이어야 합니다."
  }
}

variable "instance_class" {
  description = "Aurora 인스턴스 클래스. 기본값 db.r7g.4xlarge는 docs/capacity.md의 \"Aurora\" 절에서 도출한다"
  type        = string
  default     = "db.r7g.4xlarge"
}

variable "instance_count" {
  description = "리전별 Aurora 인스턴스 수. 기본값 2는 docs/capacity.md의 \"Aurora\" 절에서 도출한다. 리전마다 2대를 서로 다른 가용 영역에 둔다"
  type        = number
  default     = 2
  validation {
    condition     = var.instance_count >= 2 && var.instance_count <= 16 && floor(var.instance_count) == var.instance_count
    error_message = "instance_count는 2에서 16 사이의 정수여야 합니다."
  }
}

variable "tags" {
  description = "모든 리소스에 병합할 공통 태그"
  type        = map(string)
  default     = {}
}
