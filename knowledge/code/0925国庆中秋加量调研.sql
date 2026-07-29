SELECT a.store_code
      ,st.store_name
      ,SUM(a.real_qty) AS real_qty
FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
JOIN (SELECT store_code,store_name
        FROM cmdm.dim_pub_store_basic 
        WHERE ds = 20230923
          AND store_name IN ('西安十一店','西安二十六店','西安二店','西安十五店','西安二十九店','西安三十三店','西安三十八店'
                        ,'西安四十二店','西安四十七店','西安五十八店','西安六店','西安九店','西安十店','西安十三店','西安十七店'
                        ,'西安十九店','西安二十店','西安二十二店','西安二十三店','西安二十七店','西安三十四店','西安三十六店'
                        ,'西安三十七店','西安四十六店','西安四十八店','西安五十三店','西安五十五店','西安六十店','西安六十四店'
                        ,'宝鸡一店','北京三店','北京十一店','北京十七店','北京十九店','北京三十五店','北京四十三店','北京五十店'
                        ,'北京五十一店','北京五十五店','北京九十三店','北京八十二店','北京二十六店','北京一百零三店','北京六十一店'
                        ,'北京六十店','西安二十八店','鄂尔多斯一店','赤峰一店','呼和浩特一店','哈尔滨三店','哈尔滨一店','长春六店'
                        ,'长春一店','哈尔滨四店','吉林二店'
                    )
        ) AS st
  ON a.store_code = st.store_code
WHERE ds = 20230520
  AND model = 'final'
  AND calc_date_t = '0'
GROUP BY a.store_code
      ,st.store_name
;

SELECT a.store_code
      ,st.store_name
      ,SUM(a.forecast_qty) AS forecast_qty
FROM alg_prd.ads_forecast_table_evaluation_all_di AS a
JOIN (SELECT store_code,store_name
        FROM cmdm.dim_pub_store_basic 
        WHERE ds = 20230923
          AND store_name IN ('西安十一店','西安二十六店','西安二店','西安十五店','西安二十九店','西安三十三店','西安三十八店'
                        ,'西安四十二店','西安四十七店','西安五十八店','西安六店','西安九店','西安十店','西安十三店','西安十七店'
                        ,'西安十九店','西安二十店','西安二十二店','西安二十三店','西安二十七店','西安三十四店','西安三十六店'
                        ,'西安三十七店','西安四十六店','西安四十八店','西安五十三店','西安五十五店','西安六十店','西安六十四店'
                        ,'宝鸡一店','北京三店','北京十一店','北京十七店','北京十九店','北京三十五店','北京四十三店','北京五十店'
                        ,'北京五十一店','北京五十五店','北京九十三店','北京八十二店','北京二十六店','北京一百零三店','北京六十一店'
                        ,'北京六十店','西安二十八店','鄂尔多斯一店','赤峰一店','呼和浩特一店','哈尔滨三店','哈尔滨一店','长春六店'
                        ,'长春一店','哈尔滨四店','吉林二店'
                    )
        ) AS st
  ON a.store_code = st.store_code
WHERE ds = 20231002
  AND model = 'final'
  AND calc_date_t = '0'
GROUP BY  a.store_code
      ,st.store_name
;



SELECT *
FROM alg_prd.ods_forecast_table_manual_df
where ds = 20230925
;