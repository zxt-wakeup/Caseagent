CREATE TABLE IF NOT EXISTS alg_prd.src_scm_config_field_mapping (
id INT COMMENT '主键Id',
  source_table STRING COMMENT '源表名',
  source_field STRING COMMENT '源字段名',
  alias STRING COMMENT '别名',
  alias_code STRING COMMENT '别名编码',
  data_type STRING COMMENT '数据类型',
  field_type INT COMMENT '区分是自建属性还是关联表属性（0是固定属性，1是自建属性,3:计算值,4:筛选值）',
  module_type STRING COMMENT '模块类型，标识适用的功能模块',
  status INT COMMENT '数据状态（0-启用，1-不启用）',
  sort INT COMMENT '字段排序',
  comment STRING COMMENT '字段说明',
  config_id INT COMMENT '配置类型表ID',
  create_time TIMESTAMP COMMENT '创建时间',
  update_time TIMESTAMP COMMENT '修改时间',
  input STRING COMMENT 'select:自定义枚举选择的值 advance-select:自定义输入框',
  choices STRING COMMENT 'input 是select的这个有值',
  modified STRING COMMENT '修改人'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='配置3') 
LIFECYCLE 100;

---- 
CREATE TABLE IF NOT EXISTS alg_prd_dev.src_scm_config_field_mapping (
id INT COMMENT '主键Id',
  source_table STRING COMMENT '源表名',
  source_field STRING COMMENT '源字段名',
  alias STRING COMMENT '别名',
  alias_code STRING COMMENT '别名编码',
  data_type STRING COMMENT '数据类型',
  field_type INT COMMENT '区分是自建属性还是关联表属性（0是固定属性，1是自建属性,3:计算值,4:筛选值）',
  module_type STRING COMMENT '模块类型，标识适用的功能模块',
  status INT COMMENT '数据状态（0-启用，1-不启用）',
  sort INT COMMENT '字段排序',
  comment STRING COMMENT '字段说明',
  config_id INT COMMENT '配置类型表ID',
  create_time TIMESTAMP COMMENT '创建时间',
  update_time TIMESTAMP COMMENT '修改时间',
  input STRING COMMENT 'select:自定义枚举选择的值 advance-select:自定义输入框',
  choices STRING COMMENT 'input 是select的这个有值',
  modified STRING COMMENT '修改人'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='配置3') 
LIFECYCLE 100;

--- 
CREATE TABLE IF NOT EXISTS alg_prd.src_scm_config_field_type(
  id INT COMMENT '主键Id',
  config_name STRING COMMENT '配置项名称',
  config_code STRING COMMENT '配置项code',
  is_delete INT COMMENT '是否删除（0-正常，1-删除）',
  create_time TIMESTAMP COMMENT '创建时间',
  update_time TIMESTAMP COMMENT '修改时间'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='配置2') 
LIFECYCLE 100;
--- 
CREATE TABLE IF NOT EXISTS alg_prd_dev.src_scm_config_field_type(
  id INT COMMENT '主键Id',
  config_name STRING COMMENT '配置项名称',
  config_code STRING COMMENT '配置项code',
  is_delete INT COMMENT '是否删除（0-正常，1-删除）',
  create_time TIMESTAMP COMMENT '创建时间',
  update_time TIMESTAMP COMMENT '修改时间'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='配置2') 
LIFECYCLE 100;

---
CREATE TABLE IF NOT EXISTS alg_prd.src_scm_config_field_value_group (
  id INT COMMENT '主键Id',
  module_type_id INT COMMENT '模块下自增id',
  module_type STRING COMMENT '模块类型，标识适用的功能模块',
  config_values_json STRING COMMENT '配置值的json形式,中台使用',
  effect_time TIMESTAMP COMMENT '生效时间',
  failure_time TIMESTAMP COMMENT '失效时间',
  status INT COMMENT '数据状态（0-有效，1-失效）',
  create_time TIMESTAMP COMMENT '创建时间',
  update_time TIMESTAMP COMMENT '修改时间',
  config_id INT COMMENT '配置类型表ID',
  priority INT COMMENT '优先级',
  config_view_json STRING COMMENT '前端json',
  create_name STRING COMMENT '创建人',
  update_name STRING COMMENT '更新人'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='配置1') 
LIFECYCLE 100;


---
CREATE TABLE IF NOT EXISTS alg_prd_dev.src_scm_config_field_value_group (
  id INT COMMENT '主键Id',
  module_type_id INT COMMENT '模块下自增id',
  module_type STRING COMMENT '模块类型，标识适用的功能模块',
  config_values_json STRING COMMENT '配置值的json形式,中台使用',
  effect_time TIMESTAMP COMMENT '生效时间',
  failure_time TIMESTAMP COMMENT '失效时间',
  status INT COMMENT '数据状态（0-有效，1-失效）',
  create_time TIMESTAMP COMMENT '创建时间',
  update_time TIMESTAMP COMMENT '修改时间',
  config_id INT COMMENT '配置类型表ID',
  priority INT COMMENT '优先级',
  config_view_json STRING COMMENT '前端json',
  create_name STRING COMMENT '创建人',
  update_name STRING COMMENT '更新人'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='配置1') 
LIFECYCLE 100;
---
CREATE TABLE IF NOT EXISTS alg_prd.src_bi_tab_help_topic(
  help_topic_id  INT COMMENT '1'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='配置4') 
LIFECYCLE 100;

--
CREATE TABLE IF NOT EXISTS alg_prd_dev.src_bi_tab_help_topic(
  help_topic_id  INT COMMENT '1'
) 
PARTITIONED BY (ds STRING) 
STORED AS ALIORC  
TBLPROPERTIES ('columnar.nested.type'='true',
         'comment'='配置4') 
LIFECYCLE 100;