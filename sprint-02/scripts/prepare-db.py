#!/usr/bin/env python3
"""Добавляет только учебные объекты выбранной компании в уже работающую БД."""
import json, subprocess, sys
from pathlib import Path
root=Path(__file__).resolve().parents[2]
def call(args, **kw):
    return subprocess.run(['docker','compose',*args],cwd=root,check=True,**kw)
try:
    code=call(['exec','-T','app','printenv','UNIT_CODE'],capture_output=True,text=True).stdout.strip()
    v=next(v for v in json.loads((root/'sprint-02/variants.json').read_text()) if v['unit_code']==code)
    with (root/'sprint-02/sql'/f"{v['schema']}.sql").open('rb') as f:
        call(['exec','-T','db','psql','-X','-v','ON_ERROR_STOP=1','-v',f'unit_code={code}','-U','labuser','-d','labdb'],stdin=f)
    actual=call(['exec','-T','db','psql','-X','-At','-v','ON_ERROR_STOP=1','-U','labuser','-d','labdb','-c',f"SELECT DISTINCT unit_code FROM {v['schema']}.{v['table']} ORDER BY unit_code"],capture_output=True,text=True).stdout.strip()
    if actual!=code: raise ValueError('Учебные строки не соответствуют текущему варианту; остановитесь и согласуйте с преподавателем.')
    print(f"Готово: {code}, {v['schema']}.{v['table']}")
except (StopIteration,ValueError,subprocess.CalledProcessError) as e:
    print(f'Подготовка не завершена: {e}',file=sys.stderr);sys.exit(1)
