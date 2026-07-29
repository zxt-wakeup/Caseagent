--odps sql 
--********************************************************************--
--创建时间:2025-07-02 14:33:25
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;
WITH base as (
    SELECT 
        t1.*,t4.dish_name
        ,IF(t2.pos_store_id IS NOT NULL,1,0) AS is_click
        ,IF(t3.pos_store_id IS NOT NULL,1,0) AS is_order
        ,IF(t2.pos_store_id IS NOT NULL AND t3.pos_store_id IS NOT NULL,1,0) AS is_click_order
    FROM 
    (
        select *
        from (
            SELECT *
                ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
            FROM alg_prd.dwd_alg_dish_recommend_event_show_di
            WHERE ds = '${bizdate}'
        )
        where rn=1
    )t1 
    LEFT JOIN 
    (
        SELECT  *
        FROM (
            SELECT pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
                ,ROW_NUMBER() OVER (PARTITION BY pos_store_id,bill_no,dish_code,mbr_id,label_id ORDER BY ts DESC) AS rn
            FROM alg_prd.dwd_alg_dish_recommend_event_click_di
            WHERE ds = '${bizdate}' and add_result='加' and is_success='成功'
            --GROUP BY pos_store_id,bill_no,dish_code,mbr_id,label_id,label_name
        )
        WHERE rn=1
    )t2 ON t1.pos_store_id=t2.pos_store_id and t1.bill_no=t2.bill_no and t1.dish_code=t2.dish_code and t1.mbr_id=t2.mbr_id
        and t1.label_id=t2.label_id and t1.label_name=t2.label_name
    LEFT JOIN 
    (
        SELECT pos_store_id,bill_no,dish_code,mbr_id
        from edw_prd.dwd_trd_order_di a
        where a.ds = '${bizdate}'
        GROUP BY pos_store_id,bill_no,dish_code,mbr_id
    )t3 ON t1.pos_store_id=t3.pos_store_id and t1.bill_no=t3.bill_no and t1.dish_code=t3.dish_code and t1.mbr_id=t3.mbr_id
    LEFT JOIN 
    (
        SELECT pos_store_id,dish_code,max(dish_name) as dish_name
        from cmdm.dim_itm_dish a 
        where a.ds=MAX_PT('cmdm.dim_itm_dish') 
        and a.dish_unicode is not null and a.dish_unicode<>'' 
        and dish_name NOT LIKE '%测试%' 
        GROUP BY pos_store_id,dish_code
    )t4 ON t1.dish_code=t4.dish_code and t1.pos_store_id=t4.pos_store_id
)

INSERT OVERWRITE TABLE alg_prd.dws_alg_dish_recommend_evaluation_di PARTITION (ds='${bizdate}')
SELECT 
    mbr_id,
    mbr_level,
    store_code,
    pos_store_id,
    store_name,
    bill_no,
    dish_code,
    label_id,
    dish_name,
    is_click,
    is_order,
    is_click_order,
    ts,
    label_name
FROM base 



-- CREATE TABLE IF NOT EXISTS dws_alg_dish_recommend_evaluation_di(
-- 	mbr_id STRING COMMENT '会员ID',
--     mbr_level STRING COMMENT '会员等级',
--     store_code STRING COMMENT '门店编码',
--     pos_store_id STRING COMMENT 'POS门店ID',
--     store_name STRING COMMENT '门店名称',
--     bill_no STRING COMMENT '账单号',
--     dish_code STRING COMMENT '菜品code',
--     label_id STRING COMMENT '菜品labelid',
--     dish_name STRING COMMENT '菜品name',
--     is_click BIGINT COMMENT '是否点击',
--     is_order BIGINT COMMENT '是否下单',
--     is_click_order BIGINT COMMENT '是否点击且下单',
--     ts DATETIME COMMENT '时间'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='推荐效果');
