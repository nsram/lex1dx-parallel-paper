"""Load the scaling runs.csv and run.log phase fields of one replication run."""
import re, pandas as pd, numpy as np
import os
HASH=['bounds_hash','centers_hash','upper_hash','sse_bits']

def parse_log(path):
    rows=[]
    for line in open(path,errors='ignore'):
        if not line.startswith('CELL '): continue
        d=dict(kv.split('=',1) for kv in line.split()[1:] if '=' in kv)
        rows.append(d)
    df=pd.DataFrame(rows)
    for c in ['prelude_s','summarize_s','sort_phase_s']:
        if c in df: df[c]=pd.to_numeric(df[c],errors='coerce')
    df['k']=pd.to_numeric(df['k']).astype(int)
    return df[['dataset','method','k','threads','prelude_s','summarize_s','sort_phase_s']] if 'prelude_s' in df else df

def load(path):
    d=pd.read_csv(path+'runs.csv',dtype={'threads':str})
    d['threads']=d['threads'].str.replace(r'\.0$','',regex=True)
    lg=parse_log(path+'run.log')
    lg['threads']=lg['threads'].astype(str)
    lg=lg.drop_duplicates(['dataset','method','k','threads'],keep='last')
    d=d.merge(lg,on=['dataset','method','k','threads'],how='left')
    d['family']=d.dataset.str.extract(r'^(uniform|normal|lognormal)')[0].fillna(d.dataset)
    return d

def big(d):
    return d[d.n>=4_000_000]
