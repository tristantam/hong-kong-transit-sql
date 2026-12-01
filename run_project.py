"""Rebuild the SQLite database and query exports using Python's standard library.
Run: python3 run_project.py
Optional source: python3 run_project.py /path/to/table21s_eng.csv
"""
from pathlib import Path
import calendar
import csv
from decimal import Decimal
import hashlib
import json
import math
import sqlite3
import sys

ROOT = Path(__file__).resolve().parent

def build(source=None):
    source = Path(source) if source else ROOT/'data/table21s_eng.csv'
    with source.open(encoding='utf-8-sig',newline='') as f:
        reader=csv.DictReader(f)
        columns=['YR_MTH','MODE','TTD_PTO_CODE','RAIL_LINE','AVG_DAILY_PAX','AVG_DAILY_PAX_INDI']
        if reader.fieldnames != columns:
            raise ValueError('Source headers changed. Review the data dictionary before importing.')
        rows=list(reader)
    for r in rows:
        key=r['YR_MTH']
        if len(key)!=6 or not key.isdigit() or not 1<=int(key[4:])<=12:
            raise ValueError(f'Invalid month: {key}')
        value=Decimal(r['AVG_DAILY_PAX'])
        if not value.is_finite() or value<0:
            raise ValueError(f'Invalid passenger value: {r}')
        if r['AVG_DAILY_PAX_INDI'] not in ('','#','*'):
            raise ValueError(f'Unknown source flag: {r}')
    db=ROOT/'hong_kong_transit.db'
    temp=ROOT/'build.tmp.db'
    if temp.exists(): temp.unlink()
    con=sqlite3.connect(temp)
    try:
        con.executescript((ROOT/'sql/01_setup.sql').read_text())
        con.executemany('INSERT INTO ridership VALUES (?,?,?,?,?,?)',
                        [tuple(r[k] for k in columns) for r in rows])
        lo,hi=min(r['YR_MTH'] for r in rows),max(r['YR_MTH'] for r in rows)
        y,m=int(lo[:4]),int(lo[4:])
        months=[]
        while f'{y:04}{m:02}'<=hi:
            months.append((f'{y:04}{m:02}',f'{y:04}-{m:02}-01',y,m,calendar.monthrange(y,m)[1]))
            y,m=(y+1,1) if m==12 else (y,m+1)
        con.executemany('INSERT INTO dim_month VALUES (?,?,?,?,?)',months)
        con.executescript((ROOT/'sql/saved_views.sql').read_text())
        con.commit()
        results={}
        (ROOT/'results').mkdir(exist_ok=True)
        for script in sorted((ROOT/'sql').glob('0[2-7]_*.sql')):
            cur=con.execute(script.read_text())
            names=[x[0] for x in cur.description]
            values=cur.fetchall()
            results[script.stem]=[dict(zip(names,x)) for x in values]
            with (ROOT/'results'/f'{script.stem}.csv').open('w',newline='') as f:
                writer=csv.writer(f); writer.writerow(names); writer.writerows(values)
        audit={r['check_name']:r['result'] for r in results['02_quality']}
        for k in ['duplicate_keys','rows_lost_in_joins','negative_or_missing_values',
                  'missing_calendar_months','months_without_seven_modes']:
            if audit[k]!=0: raise ValueError(f'Data audit failed: {k}={audit[k]}')
        # Independent arithmetic from raw CSV, without SQL views.
        for row in results['03_latest_mix']:
            mode=con.execute('SELECT mode_code FROM dim_mode WHERE mode_name=?',(row['mode_name'],)).fetchone()[0]
            expected=sum(Decimal(r['AVG_DAILY_PAX'])*1000 for r in rows
                         if r['YR_MTH']==hi and r['MODE']==mode)
            assert abs(float(expected)-row['daily_journeys'])<=0.51
        for row in results['04_demand_shift']:
            mode=con.execute('SELECT mode_code FROM dim_mode WHERE mode_name=?',(row['mode_name'],)).fetchone()[0]
            for year in (2018,2025):
                expected=sum(Decimal(r['AVG_DAILY_PAX'])*1000*calendar.monthrange(year,int(r['YR_MTH'][4:]))[1]
                             for r in rows if r['YR_MTH'][:4]==str(year) and r['MODE']==mode)/365
                assert abs(float(expected)-row[f'daily_{year}'])<=0.51
        shares=sum(r['journey_share_pct'] for r in results['03_latest_mix'])
        assert abs(shares-100)<0.05
        assert len(results['05_seasonality'])==12
        assert all(r['years_observed']==3 for r in results['05_seasonality'])
        assert con.execute('PRAGMA integrity_check').fetchone()[0]=='ok'
        manifest={'source_url':'https://www.td.gov.hk/datagovhk_tis/mttd-csv/en/table21s_eng.csv',
                  'data_dictionary':'https://www.td.gov.hk/datagovhk_tis/mttd-csv/en/mttd_dataspec_eng.pdf',
                  'snapshot_date':'2026-11-26','source_sha256':hashlib.sha256(source.read_bytes()).hexdigest(),
                  'checks':audit,'independent_checks':'Latest mode totals and 2018/2025 day-weighted averages agree with raw-CSV Decimal calculations within rounding tolerance.'}
        (ROOT/'results/validation.json').write_text(json.dumps(manifest,indent=2))
        (ROOT/'results/analysis.json').write_text(json.dumps(results,indent=2))
    except Exception:
        con.close(); temp.unlink(missing_ok=True); raise
    con.close()
    temp.replace(db)
    print(f'Built {db.name}: {len(rows):,} source rows; all checks passed.')
    return results

if __name__=='__main__':
    build(sys.argv[1] if len(sys.argv)>1 else None)
