--@exclude_input=cmdm.dim_pub_store_basic_simple
--odps sql 
--********************************************************************--
--创建时间:2023-06-05 14:47:57
--创建者:孙文润 
--所属主题：(进销存)
--功能说明：（ 收获执行监控系统报表 ）
--加工逻辑：
--影响说明：//描述数据影响，比如会被处理的数据及被剔除的数据
--修改说明：
--修改时间                        修改人                         修改内容
--********************************************************************--
set odps.sql.type.system.odps2 = true;



INSERT OVERWRITE TABLE alg_prd.ads_jxc_execute_monitor_df PARTITION (ds = '${bizdate}')
SELECT md.manager_region_name AS "大区经理"
      ,md.city_name AS "城市"
      ,md.manager_name AS "店经理"
      ,main_bill.shop_name AS "门店名称"
      ,main_bill.receive_bill_id AS "收货任务编码"
      ,detail_bill.open_bill_id AS "订单code"
      ,main_bill.delivery_method AS "送货类型"
      ,main_bill.receive_date AS "交货日期"
      ,shuhai_order.create_time AS "下单时间"
      ,main_bill.receiving_time AS "签收时间"
      ,IF((UNIX_TIMESTAMP(main_bill.receiving_time) - UNIX_TIMESTAMP(shuhai_order.create_time))/3600 < 1,"补单","正常单") AS is_bd
      ,ROUND((UNIX_TIMESTAMP(main_bill.receiving_time) - UNIX_TIMESTAMP(shuhai_order.create_time))/3600,2) AS sjc
FROM    udi.ods_chain_scm_receive_bill_df AS main_bill --收货单主表
LEFT JOIN cmdm.dim_pub_store_basic_simple AS md
       ON main_bill.shop_name = md.store_name
      AND md.ds = '${bizdate}'
LEFT JOIN   (SELECT  a.receive_bill_id
                       ,a.open_bill_id
                FROM    udi.ods_chain_scm_receive_bill_detail_df AS a --收货单明细
                RIGHT JOIN  (SELECT receive_bill_id
                                   ,MAX(id) AS id
                               FROM udi.ods_chain_scm_receive_bill_detail_df --收货单明细
                               WHERE ds = MAX_PT('udi.ods_chain_scm_receive_bill_detail_df')
                                GROUP BY receive_bill_id
                            ) AS b
                ON      a.id = b.id
            WHERE ds = MAX_PT('udi.ods_chain_scm_receive_bill_detail_df')
            ) AS detail_bill
      ON main_bill.receive_bill_id = detail_bill.receive_bill_id
LEFT JOIN alg_prd.src_jxc_scm_t_hi_order_df AS shuhai_order
       ON shuhai_order.order_code = detail_bill.open_bill_id
      AND shuhai_order.ds = '${bizdate}'
WHERE main_bill.delivery_method = "ZS"
  --AND main_bill.receive_date BETWEEN "2023-05-22" AND "2023-05-30"
  AND main_bill.ds = MAX_PT('udi.ods_chain_scm_receive_bill_df')
;