select * from alg_prd.ads_monitor_summary_aipush_di_new 
where ds=MAX_PT('alg_prd.ads_monitor_summary_aipush_di_new');


---
SELECT * from alg_prd_dev.ads_put_in_foundation_di 
where ds=MAX_PT('alg_prd_dev.ads_put_in_foundation_di');

--
select store_code,capacity,     
total_table, -- 桌型桌子数,
real_tabs_num -- 门店桌子数, 
from   alg_prd.dwd_put_in_foundation_di a 
where a.ds=${bizdate} and store_name='北京五十五店'
GROUP BY store_code,capacity,     
total_table, -- 桌型桌子数,
real_tabs_num;


---
select capacity from(
SELECT
  adb_time,
  a.store_code,
--   store_name,
  time,
  real_tabs_num,
  case when capacity='8人桌' then 3
  when capacity='2~4人桌' then 1
  when capacity='6人桌' then 2
  when capacity='8人以上桌' then 4
  when capacity='包间' then 5
  ELSE NULL 
  end as capacity ,
  total_table,
  busi_table_cou,
  busi_table_rate,
  pre_num,
  pre_store_num,
  pre_store_trade_num,
  max_tab_num,
  disperse_num,
  empty_tab,
  candidate,
  candidate_success,
  candidate_fail,
  user_cancel,
  ftl,
  xs_tfl,
  table_allowance,
  ds
 FROM alg_prd.dwd_put_in_foundation_di a
 WHERE ds >= '20241201' and ds<='${bizdate}' and store_name='北京五十五店' ) GROUP BY capacity;

---
SELECT  pos_store_id
            ,code,store_no
    FROM    cmdm.dim_pub_store_basic a
    LEFT JOIN   (
                    SELECT  code
                            ,sap_code
                    FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                    WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                    AND     hh = (
                                SELECT  MAX(CAST(hh AS INT))
                                FROM    udi.ods_supc_gyl_t_base_organization_hh_df
                                WHERE   ds = MAX_PT ('udi.ods_supc_gyl_t_base_organization_hh_df')
                            ) 
                ) b
    ON      a.sap_store_id = sap_code
    WHERE   ds = MAX_PT('cmdm.dim_pub_store_basic') and store_name='北京七十三店';

--
SELECT store_id
          --,capacity --最大可做人数
          ,position,total_table
    FROM udi.ods_tydc_table_shape_df AS zx
    WHERE zx.ds = MAX_PT('udi.ods_tydc_table_shape_df')
      AND zx.status = 1
      AND zx.total_table IS NOT NULL and store_id='020182'
      --AND zx.diversion_chair = 0 
;
---
select * from alg_prd_dev.ads_put_in_foundation_di 
where ds=20250226 and adb_time = 20250227;

---
select trans_inventory_all_real from alg_prd.ads_algo_material_recommend_check_df 
where ds='2025022810' and store_name='北京八十八店' ;


---
SELECT 
        store_code,material_code,SUM(onthewaynum) AS onthewaynum  
    FROM 
        alg_prd.dws_stock_goods_ontheway_snapshot_hh_df WHERE ds = '${today}' 
    AND hh = '${hh}'  and material_code='4000351' and shopname='北京八十八店' 
    AND TO_CHAR(onthewaydate,'yyyymmdd') >= '${today-6}'
    GROUP BY 
        store_code,material_code;