WITH tb AS (
    SELECT receive_bill_id
          ,material_id --未收货
          ,material_name
          ,sweetness  --甜度
            ,receive_time
	from udi.src_chain_scm_receive_bill_detail_time11_df --收货单明细
    WHERE ds >= 20241101 
        AND REPLACE(SUBSTR(receive_time,1,10),'-','') >= 20241101
        AND ((open_bill_status!="cancel" and consignment_order_id is null) or (consignment_order_item_status!="CANCEL" and consignment_order_id is not null ))
)
,tb2 AS (   
        SELECT   info.store_code --门店编码
                ,info.store_name  --门店名称
                ,detail.material_id --物料编码 
                ,detail.material_name
                ,detail.receive_time
                ,main.receive_date AS receive_time_2
                ,detail.sweetness  --甜度
            FROM tb AS detail
            JOIN(
                select * 
                from udi.src_chain_scm_receive_bill_time11_df 
                WHERE ds = '${bizdate}'
                --AND REPLACE(SUBSTR(receive_date,1,10),'-','') = '${bizdate}'
                AND REPLACE(SUBSTR(receive_date,1,10),'-','') >= 20241101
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
            WHERE store_name LIKE '北京%'
              AND detail.material_id = '4002837'
)
SELECT store_code AS 门店编码
      ,store_name  AS 门店名称
      ,material_id AS 物料编码 
      ,material_name AS 物料名称
      ,receive_time AS 收货时间
      ,receive_time_2 AS 收货时间2
      ,sweetness AS 甜度
FROM tb2
;