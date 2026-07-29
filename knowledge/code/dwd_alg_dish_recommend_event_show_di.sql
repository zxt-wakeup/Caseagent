--@exclude_input=udi.src_emr_events_di
--odps sql 
--********************************************************************--
--创建时间:2025-07-02 10:11:24
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

with recommed_show as (
    SELECT 
        a.*,b.store_code
    FROM (
        select 
            CONCAT(ys, ms, ds) AS ds,
            value,
            GET_JSON_OBJECT(value,'$.event_name') AS event_name,
            GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header'),'$.custom'),'$.store_code') AS pos_store_id,
            GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header'),'$.custom'),'$.store_name') AS store_name,
            GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header'),'$.custom'),'$.bill_code') AS bill_no,
            GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header'),'$.custom'),'$.vip_id') AS mbr_id,
            GET_JSON_OBJECT(GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.header'),'$.custom'),'$.vip_level') AS mbr_level,
            GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.params'),'$.activity_dish_list') AS dish_list,
            GET_JSON_OBJECT(GET_JSON_OBJECT(value,'$.params'),'$.source') AS source,
            FROM_UNIXTIME(CAST(timestamp / 1000 AS BIGINT)) AS ts
            
        from udi.src_emr_events_di 
        where CONCAT(ys, ms, ds) = '${bizdate}' 
            and GET_JSON_OBJECT(value,'$.event_name')='dc_after_order_dish_show' limit 500
    )a 
    LEFT JOIN (
        select *
        from cmdm.dim_pub_store_basic
        where ds='${bizdate}'
    )b 
    ON a.pos_store_id=b.pos_store_id
)
,base as (
    SELECT 
        mbr_id,mbr_level,store_code,pos_store_id,store_name,bill_no,ts,source,dish_code, label_source, label_id, label_name,1 as dish_rank
    FROM recommed_show lateral view 
    json_tuple(get_json_object(dish_list, concat('$[', 0, ']')),'dish_code','label_source', 'label_id', 'label_name') q AS dish_code, label_source, label_id, label_name

    UNION 
    SELECT 
        mbr_id,mbr_level,store_code,pos_store_id,store_name,bill_no,ts,source,dish_code, label_source, label_id, label_name,2 as dish_rank
    FROM recommed_show lateral view 
    json_tuple(get_json_object(dish_list, concat('$[', 1, ']')),'dish_code','label_source', 'label_id', 'label_name') q AS dish_code, label_source, label_id, label_name
 
    UNION
    SELECT 
        mbr_id,mbr_level,store_code,pos_store_id,store_name,bill_no,ts,source,dish_code, label_source, label_id, label_name,3 as dish_rank
    FROM recommed_show lateral view 
    json_tuple(get_json_object(dish_list, concat('$[', 2, ']')),'dish_code','label_source', 'label_id', 'label_name') q AS dish_code, label_source, label_id, label_name

    UNION
    SELECT 
        mbr_id,mbr_level,store_code,pos_store_id,store_name,bill_no,ts,source,dish_code, label_source, label_id, label_name,4 as dish_rank
    FROM recommed_show lateral view 
    json_tuple(get_json_object(dish_list, concat('$[', 3, ']')),'dish_code','label_source', 'label_id', 'label_name') q AS dish_code, label_source, label_id, label_name

    UNION
    SELECT 
        mbr_id,mbr_level,store_code,pos_store_id,store_name,bill_no,ts,source,dish_code, label_source, label_id, label_name,5 as dish_rank
    FROM recommed_show lateral view 
    json_tuple(get_json_object(dish_list, concat('$[', 4, ']')),'dish_code','label_source', 'label_id', 'label_name') q AS dish_code, label_source, label_id, label_name

    UNION
    SELECT 
        mbr_id,mbr_level,store_code,pos_store_id,store_name,bill_no,ts,source,dish_code, label_source, label_id, label_name,6 as dish_rank
    FROM recommed_show lateral view 
    json_tuple(get_json_object(dish_list, concat('$[', 5, ']')),'dish_code','label_source', 'label_id', 'label_name') q AS dish_code, label_source, label_id, label_name

)

INSERT OVERWRITE TABLE alg_prd.dwd_alg_dish_recommend_event_show_di PARTITION(ds='${bizdate}')
SELECT 
    mbr_id,mbr_level,store_code,pos_store_id,store_name,bill_no,dish_code,label_id,ts,label_name,source,dish_rank
FROM base

-- DROP TABLE alg_prd.dwd_alg_dish_recommend_event_show_di

-- DROP TABLE dwd_alg_dish_recommend_event_show_di;
-- CREATE TABLE IF NOT EXISTS dwd_alg_dish_recommend_event_show_di(
-- 	mbr_id STRING COMMENT '会员ID',
--     mbr_level STRING COMMENT '会员等级',
--     store_code STRING COMMENT '门店编码',
--     pos_store_id STRING COMMENT 'POS门店ID',
--     store_name STRING COMMENT '门店名称',
--     bill_no STRING COMMENT '账单号',
--     dish_code STRING COMMENT '菜品code',
--     label_id STRING COMMENT '菜品labelid',
--     ts DATETIME COMMENT '时间'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='推荐曝光');