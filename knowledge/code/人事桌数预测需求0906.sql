SELECT a.ds,b.store_name,SUM(forecast_qty),SUM(real_qty)
FROM alg_prd.ads_forecast_table_evaluation_di AS a
JOIN cmdm.dim_pub_store_basic AS b
  ON a.store_code = b.store_code
 AND b.ds = MAX_PT('cmdm.dim_pub_store_basic')
WHERE a.model = 'final'
  AND a.ds >= 20240901
  AND a.ds <= 20240906
  AND b.store_name IN ('长春二店','吴川一店','青岛四店','大连六店','湛江一店','广州三十二店','青岛十六店'
                      ,'沈阳四店','湛江二店','茂名一店','哈尔滨四店','佛山十七店','大庆一店','本溪一店'
                      ,'淄博四店','茂名二店','广州二十四店','湛江四店','赤峰一店','佛山五店','肇庆二店'
                      ,'包头一店','延吉一店','四平一店','廉江一店','上海五十三店','青岛十三店','台山一店','上海六十五店')
GROUP BY b.store_name,a.ds
;
