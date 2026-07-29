--odps sql 
--********************************************************************--
--创建时间:2023-07-12 14:44:51
--创建者:孙文润 
--所属主题：(例如：人事域)
--功能说明：（例如：模型缓冲层-人事域-职员岗位维度表模型表）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;

 SELECT  *
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
;
drop table ls_0829;
SELECT count(1)
FROM ls_0829
---查看过去一个月物料开货情况
create table ls_0829 AS 
SELECT province_name,city_name,
        c.sap_code          -- sap门店编码
        ,c.short_name       -- 门店简称
        --,COUNT(DISTINCT REPLACE(SUBSTR(a.delivery_date,1,10),'-','')) AS delivery_date    -- 交货日期
        ,REPLACE(SUBSTR(a.delivery_date,1,10),'-','') AS "日期"
    FROM (
        SELECT  
            order_code      -- 订单编码
            ,customer_code  -- 顾客编码
            ,delivery_date  -- 交货日期
        FROM udi.ods_supc_gyl_t_hi_order_hh_df 
        WHERE ds=${today}
        AND hh=${hour}
        AND split_group <> 'ZS'
        -- AND delivery_date >= TO_DATE(${today},'yyyymmdd') 
        -- AND delivery_date < DATEADD(TO_DATE(${today},'yyyymmdd'),2,'dd')
        ) a 
    INNER JOIN (
        SELECT  
            order_code          -- 订单编码
            ,sap_product_code   -- 物料编码
            ,item_status        -- 物料状态
            ,nvl(real_ship_num,order_num) as real_ship_num  -- 实收数量
            ,unit_no            -- 物料开货单位编码
        FROM  udi.ods_supc_gyl_t_hi_order_item_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) b 
    ON a.order_code = b.order_code
    INNER JOIN (
        SELECT  
            code            -- 顾客编码
            ,sap_code       -- sap门店编码
            ,short_name     -- 门店简称
            ,level          -- 门店级别
        FROM  udi.ods_supc_gyl_t_base_organization_hh_df 
        WHERE  ds=${today}
        AND hh=${hour}
        ) c 
    ON a.customer_code = c.code
    JOIN (SELECT province_name,city_name,sap_store_id,store_name
            FROM cmdm.dim_pub_store_basic_lite
            WHERE ds = 20230828
            AND store_type = '大陆') AS st 
      ON c.sap_code = st.sap_store_id
    WHERE REPLACE(SUBSTR(a.delivery_date,1,10),'-','') >= '20230801'
      --AND REPLACE(SUBSTR(a.delivery_date,1,10),'-','') <= '20230710'
      --AND st.store_name LIKE '%北京%'
      --AND b.sap_product_code IN ('3003026','3005198','3003027','','3002738')
    GROUP BY  province_name,city_name,c.sap_code,c.short_name,REPLACE(SUBSTR(a.delivery_date,1,10),'-','')
    ORDER BY province_name,city_name,c.sap_code,c.short_name,REPLACE(SUBSTR(a.delivery_date,1,10),'-','') DESC
;