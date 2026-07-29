

SELECT material_code,category_id,category_name
FROM udi.ods_chain_scm_material_category_rel_df
WHERE ds = 20231223
  AND parent_category_name = '杂货'
;




SELECT parent_category_name,category_name
FROM udi.ods_chain_scm_material_category_rel_df
WHERE ds = 20231223
  AND category_name = '调味酱料'
GROUP BY parent_category_name,category_name
;


,tb AS (SELECT receive_bill_id,material_id --未收货
            ,MAX(NVL(receive_time,'9999-01-01 00:00:00')) AS receive_time
	from udi.ods_chain_scm_receive_bill_detail_df --收货单明细
    WHERE ds = '${bizdate}'
        --AND receive_time IS NULL
        --AND receive_bill_id = '1726642210845945856'
        AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
	group by receive_bill_id,material_id
)
,tb2 AS (   
        SELECT   info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
                    ,MAX(NVL(receiving_time,'9999-01-01 00:00:00')) AS receive_time
            FROM tb AS detail --获取最大收货时间
            JOIN(
                select * 
                from udi.src_chain_scm_receive_bill_time11_df 
                WHERE ds = '${bizdate}'
                AND REPLACE(SUBSTR(receive_date,1,10),'-','') = '${bizdate}'
            )main 
            ON main.receive_bill_id = detail.receive_bill_id 
            LEFT OUTER JOIN(
                SELECT pos_store_id -- pos门店
                    ,store_code --门店编码
                    ,store_name  --门店名称
                FROM cmdm.dim_pub_store_basic
                WHERE ds = '${bizdate}'
            )info
            ON main.shop_id = info.pos_store_id
            GROUP BY info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
;

SELECT *
FROM udi.src_chain_scm_receive_bill_detail_time11_df
WHERE ds = '${bizdate}'
;

drop table uat.sss_1225;
create table uat.sss_1225 AS 
WITH tb AS (SELECT receive_bill_id,material_id --未收货
            ,SUM(deliver_num) AS deliver_num
            ,MAX(material_name) AS material_name
	from udi.ods_chain_scm_receive_bill_detail_df --收货单明细
    WHERE ds = '${bizdate}'
        --AND receive_time IS NULL
        --AND receive_bill_id = '1726642210845945856'
        AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
	group by receive_bill_id,material_id
)
,tb2 AS (   
        SELECT   info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
                    ,MAX(material_name) AS material_name
                    ,SUM(deliver_num) AS deliver_num
                    ,REPLACE(SUBSTR(receive_date,1,7),'-','') AS ms
                    ,COUNT(DISTINCT SUBSTR(receive_date,1,10)) AS khcs
            FROM tb AS detail --获取最大收货时间
            JOIN(
                select *
                from udi.src_chain_scm_receive_bill_time11_df 
                WHERE ds = '${bizdate}'
                AND REPLACE(SUBSTR(receive_date,1,7),'-','') >= 202309
                AND receiving_status = '1'
                --AND shop_name = '北京四十五店'
            )main 
            ON main.receive_bill_id = detail.receive_bill_id 
            LEFT OUTER JOIN(
                SELECT pos_store_id -- pos门店
                    ,store_code --门店编码
                    ,store_name  --门店名称
                FROM cmdm.dim_pub_store_basic
                WHERE ds = '${bizdate}'
            )info
            ON main.shop_id = info.pos_store_id
        --WHERE info.store_name = '北京四十五店'
            GROUP BY info.store_code --门店编码
                    ,info.store_name  --门店名称
                    ,detail.material_id --物料编码 
                    ,REPLACE(SUBSTR(receive_date,1,7),'-','')
)
,fl AS ( SELECT material_code,category_id,category_name
        FROM udi.ods_chain_scm_material_category_rel_df
        WHERE ds = 20231223
        --AND parent_category_name = '常温'
        AND category_name = '调味酱料')
,st AS (
    SELECT store_code,store_name,ms
          ,SUM(customer_num_total) AS customer_num_total
          ,SUM(buss_table_num_total_mainland) AS buss_table_num_total_mainland
    FROM uds.ads_trd_assess_daily_report_mi
    WHERE ms IN ('202309','202310','202311','202312')
    --AND store_name = '北京新四店'
    GROUP BY store_code,store_name,ms
)
--所有杂货  店   日  物料分类（二级） 物料  到货数   消费桌数  消费人数
SELECT tb2.store_code --门店编码
      ,tb2.store_name  --门店名称
      ,fl.category_name AS "物料二级分类"
      ,tb2.material_id AS "物料编码" 
      ,tb2.material_name AS "物料名称"
      ,tb2.ms AS "到货日期"
      ,khcs AS "开货天数"
      ,tb2.deliver_num AS "到货数"
      ,st.customer_num_total "就餐人数"
      ,st.buss_table_num_total_mainland AS "营业桌数"
FROM tb2
JOIN fl 
  ON tb2.material_id = fl.material_code
JOIN st 
  ON tb2.store_code = st.store_code
 AND tb2.ms = st.ms
--WHERE tb2.store_name = '北京新四店'
    ;
SELECT * FROM uat.sss_1225;