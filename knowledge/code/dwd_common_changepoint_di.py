from odps import ODPS                                                                                                           
from odps import options
import pandas as pd
options.tunnel.use_instance_tunnel = True
options.tunnel.limit_instance_tunnel = False

def get_ds_list(ds):
    sql = """
    select a.ds
    from
    (
        select to_char(date_time,'yyyymmdd') as ds,day_of_week,is_working_day 
        from cmdm.dim_date_ya
        where to_char(date_time,'yyyymmdd')<={ds} 
    ) a join
    (
       select day_of_week,is_working_day 
       from cmdm.dim_date_ya 
       where to_char(date_time,'yyyymmdd')={ds} 
       and ((day_of_week <=5 and is_working_day=1 ) or (day_of_week >5 and is_working_day=0 ))
    ) b on a.day_of_week=b.day_of_week and a.is_working_day=b.is_working_day
    order by a.ds desc limit 60
    """.format(ds=ds)
    reader = o.execute_sql(sql).open_reader()
    rslt = []
    for record in reader:
        rslt.append(record["ds"])
    return rslt
                
def get_data(ds,ds_list):       
        
    str_ds_list = ','.join(ds_list)
    sql = """
    with his_data as (
        select ds,store_code,is_changepoint,qty
        from alg_prd.dwd_common_changepoint_di
        where ds in ({his_ds}) 
    ),
    cur_data as (
        select cast({ds} as string) as ds,a.store_code,0 as is_changepoint,b.qty
        from
        (
            select store_code
            from cmdm.dim_pub_store_basic
            where ds={ds} and store_type='大陆' and store_status_code=0
        ) a join (
            select store_code,sum(busi_table_cou) as qty
            from edw_prd.dwd_trd_pos_bill_di
            where ds={ds} and pay_status = 2
            group by store_code
        ) b on a.store_code = b.store_code
        where b.qty>=20
    )
    select * from cur_data 
    union all
    select * from his_data
    order by store_code,ds
    """.format(his_ds = str_ds_list,ds = ds)
    reader = o.execute_sql(sql).open_reader()
    data = [] 

    for record in reader:
        r = [record[i] for i in range(len(record))]
        data.append(r)

    df = pd.DataFrame(data)
    df.columns = ["ds","store_code","is_changepoint","qty"]
    return df


import numpy as np
import sys
from   scipy.stats import norm
from   scipy.special import logsumexp


# -----------------------------------------------------------------------------

def bocd(data, model, hazard):
    """Return run length posterior using Algorithm 1 in Adams & MacKay 2007.
    """
    # 1. Initialize lower triangular matrix representing the posterior as
    #    function of time. Model parameters are initialized in the model class.
    #    
    #    When we exponentiate R at the end, exp(-inf) --> 0, which is nice for
    #    visualization.
    #
    T           = len(data)
    log_R       = -np.inf * np.ones((T+1, T+1))
    log_R[0, 0] = 0              # log 0 == 1
    pmean       = np.empty(T)    # Model's predictive mean.
    pvar        = np.empty(T)    # Model's predictive variance. 
    log_message = np.array([0])  # log 0 == 1
    log_H       = np.log(hazard)
    log_1mH     = np.log(1 - hazard)

    for t in range(1, T+1):
        # 2. Observe new datum.
        x = data[t-1]

        # Make model predictions.
        pmean[t-1] = np.sum(np.exp(log_R[t-1, :t]) * model.mean_params[:t])
        pvar[t-1]  = np.sum(np.exp(log_R[t-1, :t]) * model.var_params[:t])
        
        # 3. Evaluate predictive probabilities.
        log_pis = model.log_pred_prob(t, x)

        # 4. Calculate growth probabilities.
        log_growth_probs = log_pis + log_message + log_1mH

        # 5. Calculate changepoint probabilities.
        log_cp_prob = logsumexp(log_pis + log_message + log_H)

        # 6. Calculate evidence
        new_log_joint = np.append(log_cp_prob, log_growth_probs)

        # 7. Determine run length distribution.
        log_R[t, :t+1]  = new_log_joint
        log_R[t, :t+1] -= logsumexp(new_log_joint)

        # 8. Update sufficient statistics.
        model.update_params(t, x)

        # Pass message.
        log_message = new_log_joint

    R = np.exp(log_R)
    return R, pmean, pvar


# -----------------------------------------------------------------------------


class GaussianUnknownMean:
    
    def __init__(self, mean0, var0, varx):
        """Initialize model.
        
        meanx is unknown; varx is known
        p(meanx) = N(mean0, var0)
        p(x) = N(meanx, varx)
        """
        self.mean0 = mean0
        self.var0  = var0
        self.varx  = varx
        self.mean_params = np.array([mean0])
        self.prec_params = np.array([1/var0])
    
    def log_pred_prob(self, t, x):
        """Compute predictive probabilities \pi, i.e. the posterior predictive
        for each run length hypothesis.
        """
        # Posterior predictive: see eq. 40 in (Murphy 2007).
        post_means = self.mean_params[:t]
        post_stds  = np.sqrt(self.var_params[:t])
        return norm(post_means, post_stds).logpdf(x)
    
    def update_params(self, t, x):
        """Upon observing a new datum x at time t, update all run length 
        hypotheses.
        """
        # See eq. 19 in (Murphy 2007).
        new_prec_params  = self.prec_params + (1/self.varx)
        self.prec_params = np.append([1/self.var0], new_prec_params)
        # See eq. 24 in (Murphy 2007).
        new_mean_params  = (self.mean_params * self.prec_params[:-1] + \
                            (x / self.varx)) / new_prec_params
        self.mean_params = np.append([self.mean0], new_mean_params)

    @property
    def var_params(self):
        """Helper function for computing the posterior variance.
        """
        return 1./self.prec_params + self.varx

# -----------------------------------------------------------------------------

def generate_data(varx, mean0, var0, T, cp_prob):
    """Generate partitioned data of T observations according to constant
    changepoint probability `cp_prob` with hyperpriors `mean0` and `prec0`.
    """
    data  = []
    cps   = []
    meanx = mean0
    for t in range(0, T):
        if np.random.random() < cp_prob:
            meanx = np.random.normal(mean0, var0)
            cps.append(t)
        data.append(np.random.normal(meanx, varx))
    return data, cps





# -----------------------------------------------------------------------------
def checkCP(data,T):
    T      = len(data)   # Number of observations.
    hazard = 5.0/100  # Constant prior on changepoint probability.
    mean0 = np.mean(data[:T-1])
    var0 = np.var(data[:T-1])
    
    varx = var0
    change_list = []
    model          = GaussianUnknownMean(mean0, var0, varx)
    R, pmean, pvar = bocd(data, model, hazard)
   
    
    n1=0.0
    n2=0.0
    for j in range(0,len(R[T])):
        n1+=(j+1)*R[T][j]
        n2+=(j+1)*R[T-1][j]
    
    if n1*2<n2:
        return -1 if data[-1] < mean0 else 1
    
    return 0



def get_black_ds(store_code,df):
    s = df[["ds","qty","is_changepoint"]]
    cnt = len(s)
    data = list(s["qty"])
    dss = list(s["ds"])
    is_changepoint_list  = list(s["is_changepoint"])
    
    if len(data)<4:
        return []
    if dss[-1] != ds or data[-1]<20:
        return []
    
    cut = 0
    series = []
    n = 0
    last_flag = 0
    for i in range(len(dss)-1):
        if is_changepoint_list[i]==0:
            series.append(data[i])
            n = 0
        else:
            if is_changepoint_list[i] == last_flag:
                n+=1
                if n == 3:
                    series=data[i-2:i+1]
                    n = 0
        last_flag = is_changepoint_list[i]
    
    
    check_data = series + [data[i]]
    t = checkCP(check_data,len(check_data))

    return [str(store_code),data[-1],t]
    

ds = args['bizdate']

ds_list = get_ds_list(ds)
if len(ds_list) == 0:
    sys.exit(0)

df = get_data(ds,ds_list)
store_list = list(df["store_code"].unique())
rslt_data = []
for store in store_list:
    df_tmp = df[df["store_code"]==store]
    r = get_black_ds(store,df_tmp)
    if len(r) == 3:
        rslt_data.append(r)

if len(rslt_data) > 0:
    table = o.get_table('alg_prd.dwd_common_changepoint_di')
    table.delete_partition('ds='+ds, if_exists=True)  
    o.write_table('alg_prd.dwd_common_changepoint_di', rslt_data, partition='ds='+ds, create_partition=True)