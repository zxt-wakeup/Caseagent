---找到新套餐
SELECT dish_code,dish_name 
                    FROM udi.ods_pcm_pro_dish_df
                    WHERE ds = '${bizdate}' 
                    AND dr = 'N'
                    AND dish_type = '4'
GROUP BY dish_code,dish_name 
---修改套餐目录
--https://haidilao.feishu.cn/wiki/wikcnUsS1kU6dPBq3xHTYUcN0hh
--补数据