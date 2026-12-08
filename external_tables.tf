
# AWS S3 integration with minimal fields set.
resource "snowflake_storage_integration_aws" "STG_INTEGR_FOR_EXTERNAL_EXAMPLE_TABLES_IN_S3" {
  provider = snowflake.provider_with_ACCOUNTADMIN
  name                      = "STG_INTEGR_FOR_EXTERNAL_EXAMPLE_TABLES_IN_S3"
  enabled                   = true
  storage_provider     = "S3"
  storage_allowed_locations = ["s3://snowflake-external-tables-900123204721-us-east-2-an/example/"]
  storage_aws_role_arn = "arn:aws:iam::900123204721:role/snowflake-external-tables-900123204721-us-east-2-an_Role"
}




resource "snowflake_database" "EXTARNAL_TABLES_DB" {
  name                        = "EXTARNAL_TABLES_DB"
  comment                     = "This is database to keep External Tables created by Terraform"
  data_retention_time_in_days = 5
}




resource "snowflake_schema" "BRONZE_SCHEMA_IN_EXTARNAL_TABLES_DB" {
  name                = "BRONZE"
  database            = snowflake_database.EXTARNAL_TABLES_DB.fully_qualified_name
  with_managed_access = true
  is_transient        = true
  comment             = "Bronze Schema for the External Tables database created by Terraform"

  data_retention_time_in_days     = 1
  max_data_extension_time_in_days = 20
  # external_volume                               = "<external_volume_name>"
  # catalog                                       = "<catalog_name>"
  replace_invalid_characters   = false
  default_ddl_collation        = "en_US"
  storage_serialization_policy = "COMPATIBLE"
  #  log_level                                     = "INFO"
  #  trace_level                                   = "ALWAYS"
  suspend_task_after_num_failures               = 10
  task_auto_retry_attempts                      = 10
  user_task_managed_initial_warehouse_size      = "LARGE"
  user_task_timeout_ms                          = 3600000
  user_task_minimum_trigger_interval_in_seconds = 120
  quoted_identifiers_ignore_case                = false
  enable_console_output                         = false
  pipe_execution_paused                         = false
}



resource "snowflake_account_role" "FINANCE_EXTERNAL_TABLES_ANALYST_ROLE" {
  provider = snowflake.provider_with_ACCOUNTADMIN # <--- Telling it to use the alias
  name     = "FINANCE_EXTERNAL_TABLES_ANALYST_ROLE"
  comment  = "Finance External Tables Analyst Role"
}


# ---------------------------------------------------------------------------
# Stage
# ---------------------------------------------------------------------------
resource "snowflake_stage_external_s3" "S3_BRONZE_EXTERNAL_TABLES_STAGE" {
  database = snowflake_database.EXTARNAL_TABLES_DB.name
  schema   = snowflake_schema.BRONZE_SCHEMA_IN_EXTARNAL_TABLES_DB.name
  name     = "S3_BRONZE_EXTERNAL_TABLES_STAGE"
  url      = "s3://snowflake-external-tables-900123204721-us-east-2-an/example/"
  storage_integration  = snowflake_storage_integration_aws.STG_INTEGR_FOR_EXTERNAL_EXAMPLE_TABLES_IN_S3.name
}
# ---------------------------------------------------------------------------


resource "snowflake_grant_privileges_to_account_role" "EXTARNAL_TABLES_DB_usage" {
  account_role_name = snowflake_account_role.FINANCE_EXTERNAL_TABLES_ANALYST_ROLE.name
  privileges        = ["USAGE"]

  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.EXTARNAL_TABLES_DB.name
  }
}

resource "snowflake_grant_privileges_to_account_role" "BRONZE_SCHEMA_IN_EXTARNAL_TABLES_DB_usage" {
  account_role_name = snowflake_account_role.FINANCE_EXTERNAL_TABLES_ANALYST_ROLE.name
  privileges        = ["USAGE"]

  on_schema {
    schema_name = snowflake_schema.BRONZE_SCHEMA_IN_EXTARNAL_TABLES_DB.fully_qualified_name
  }
}


resource "snowflake_grant_privileges_to_account_role" "S3_BRONZE_EXTERNAL_TABLES_STAGE_usage" {
  account_role_name = snowflake_account_role.FINANCE_EXTERNAL_TABLES_ANALYST_ROLE.name
  privileges        = ["USAGE"]

  on_schema_object {
    object_type = "STAGE"
    object_name = snowflake_stage_external_s3.S3_BRONZE_EXTERNAL_TABLES_STAGE.fully_qualified_name
  }
}


