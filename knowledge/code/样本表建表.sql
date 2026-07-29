--odps sql
--********************************************************************--
-- 功能: Seq2Seq/TFT 训练样本宽表 — 建表（一次性执行）
-- 日调度 INSERT 见: dws_dish_seq2seq_train_sample_di_daily.sql
--********************************************************************--
SET odps.sql.type.system.odps2 = true;

DROP TABLE IF EXISTS argo_2_dev.dws_dish_seq2seq_train_sample_di;
CREATE TABLE IF NOT EXISTS argo_2_dev.dws_dish_seq2seq_train_sample_di (
    shop_id                     STRING   COMMENT 'POS门店ID',
    store_code                  STRING   COMMENT '门店编码',
    store_name                  STRING   COMMENT '门店名称',
    dish_code                   STRING   COMMENT '菜品编码',
    dish_unicode                STRING   COMMENT '菜品唯一编码',
    dish_name                   STRING   COMMENT '菜品名称',
    biz_date                    STRING   COMMENT '业务日yyyymmdd',
    cutoff_hour                 BIGINT   COMMENT '截断自然小时(9~23)',
    cutoff_hour_seq             BIGINT   COMMENT '截断业务序( cutoff_hour-8 )',
    input_len                   BIGINT   COMMENT '输入序列长度',
    output_len                  BIGINT   COMMENT '输出序列长度',
    input_hours                 STRING   COMMENT '输入窗口自然小时,逗号分隔,按biz_hour_seq排序',
    input_sale_qty              STRING   COMMENT '输入窗口小时销量,逗号分隔',
    output_hours                STRING   COMMENT '输出窗口自然小时,逗号分隔',
    output_sale_qty             STRING   COMMENT '输出窗口小时销量(label),逗号分隔',
    input_sale_qty_sum          DOUBLE   COMMENT '输入窗口销量合计',
    output_sale_qty_sum         DOUBLE   COMMENT '输出窗口销量合计(label合计)',
    future_weather_code         STRING   COMMENT '输出窗口逐小时天气编码,逗号分隔',
    future_air_temperature      STRING   COMMENT '输出窗口逐小时气温,逗号分隔',
    future_hour_sin             STRING   COMMENT '输出窗口逐小时sin编码,逗号分隔',
    future_hour_cos             STRING   COMMENT '输出窗口逐小时cos编码,逗号分隔',
    future_is_lunch_peak        STRING   COMMENT '输出窗口午高峰标志,逗号分隔',
    future_is_dinner_peak       STRING   COMMENT '输出窗口晚高峰标志,逗号分隔',
    date_attribute              STRING   COMMENT '业务日高低峰属性',
    is_holiday                  BIGINT   COMMENT '是否节假日',
    is_weekend                  BIGINT   COMMENT '是否周末',
    etl_time                    DATETIME COMMENT '写入时间'
)
COMMENT 'Seq2Seq/TFT训练样本(cutoff全量,MVP不含历史画像)'
PARTITIONED BY (
    ds STRING COMMENT '分区=业务日biz_date'
)
STORED AS ALIORC
TBLPROPERTIES ('comment'='菜品小时销量Seq2Seq训练样本')
LIFECYCLE 365
;
