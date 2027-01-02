resource "aws_rds_cluster" "this" {
  #checkov:skip=CKV_AWS_313:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  #checkov:skip=CKV_AWS_96:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  #checkov:skip=CKV_AWS_162:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  #checkov:skip=CKV_AWS_326:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  #checkov:skip=CKV_AWS_327:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  #checkov:skip=CKV_AWS_325:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  #checkov:skip=CKV_AWS_139:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  #checkov:skip=CKV_AWS_324:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  #checkov:skip=CKV2_AWS_8:테스트 전용 override로 실제 리소스 구성은 본 모듈의 aws_rds_cluster를 따른다
  replication_source_identifier = "synthetic-replication-source"
}
