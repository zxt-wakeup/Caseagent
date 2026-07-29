
            		SELECT store_code
            				,store_name
            				,total_less_amonut
                            ，total_more_amonut
            				,(CASE 
            					WHEN manager_region_name IN ('宋青','李朋','周浩运','杨立','周兆呈','冯湘洛','DU WEI','杨波','高洁','王淼','张璐莹','刘林毅','谢亚萍') THEN '职能'
            					ELSE manager_region_name
            				 END) AS manager_region_name
            		FROM uds.ads_itm_store_inventory_detail_di
            		WHERE ds = '20230731'
            			AND is_check = 'Y'
                        AND (total_less_amonut < 0 OR total_more_amonut > 0)
            			and store_name IN(
                            '北京六十店') 
               
            ;

SELECT *
FROM uds.ads_itm_store_inventory_detail_di
WHERE ds = '20230731'
  AND store_name = '北京六十店'
;

  SELECT *
        FROM udi.ods_chain_scm_inventory_count_details_df
        WHERE ds = MAX_PT('udi.ods_chain_scm_inventory_count_details_df')
  AND shop_name = '北京六十店'
            AND REPLACE(SUBSTR(inventory_date,1,10),'-','') = TO_CHAR(DATEADD(TO_DATE('${bizdate}','yyyymmdd'),1,'dd'),'yyyymmdd')
 ;    