select *
from dwd_anticheat_feature_label_di
where ds>=20260501 and type='label_out'
and mbr_id = 'n-145914570123968'

select
    key as mbr_id
    ,split(feature,'\\|') as feature
    ,ds
    from alg_prd.dwd_anticheat_feature_di
    where ds <= "20260512"
    and ds >= "20260412"
    and type="mbr"
    and key = 'n-145914570123968'