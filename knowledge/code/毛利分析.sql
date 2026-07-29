SELECT * from argo_2.src_feishu_argo_mid_store_df 
where ds = MAX_PT('argo_2.src_feishu_argo_mid_store_df')
and flag='是';