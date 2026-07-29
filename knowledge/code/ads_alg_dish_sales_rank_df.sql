--odps sql 
--********************************************************************--
--创建时间:2025-10-14 20:06:45
--创建者:冯毅-杜娅丽组 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

INSERT OVERWRITE TABLE alg_prd.ads_alg_dish_sales_rank_df PARTITION(ds='${bizdate}')
with dish_list as (
    select dish_code,dish_category_code 
    from alg_prd.src_feishu_taste_dish_df
    where ds=MAX_PT('alg_prd.src_feishu_taste_dish_df') and dish_category_code in ('3003')
    group by dish_code,dish_category_code
    UNION 
    SELECT dish_code,dish_category_code
    FROM udi.src_feishu_dish_category_df
    WHERE ds=MAX_PT('udi.src_feishu_dish_category_df') and dish_category_code !=3003
    GROUP BY dish_code,dish_category_code
),
rank_list as (
    select a.dish_code,
        count(distinct pos_id) pos_cnt
    from edw_prd.dwd_trd_order_di a
    INNER JOIN (
        SELECT *
        FROM cmdm.dim_mbr_basic  a 
        WHERE ds='${bizdate}' and mbr_level_code IN (3,4)
    )b on a.mbr_id = b.mbr_id
    where a.ds > TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),-90,'dd'),'yyyymmdd') 
        and nvl(dish_abnormal_status,'') not in ('retreat','freeCharge','gift','freeBenefit')--去除退赠免黑海权益
    GROUP BY a.dish_code
)

select a.dish_code,
    a.dish_category_code,
    b.pos_cnt,
    ROW_NUMBER() over(PARTITION BY dish_category_code ORDER BY pos_cnt DESC) AS rank
from dish_list a
left join rank_list b
on a.dish_code = b.dish_code
ORDER BY pos_cnt DESC


-- DROP TABLE ads_alg_dish_sales_rank_df;
-- CREATE TABLE IF NOT EXISTS ads_alg_dish_sales_rank_df(
-- 	dish_code STRING COMMENT '菜品编码',
--     dish_category_code STRING COMMENT '标签',
--     pos_cnt BIGINT  COMMENT 'pos账单数',
--     rank BIGINT COMMENT '排名'
-- ) 
-- PARTITIONED BY (ds STRING COMMENT '日期') 
-- STORED AS ALIORC  
-- TBLPROPERTIES ('columnar.nested.type'='true',
-- 	 'comment'='菜品销量数据');

-- select * from ads_alg_dish_sales_rank_df
-- where ds = '${bizdate}' and rank<=40