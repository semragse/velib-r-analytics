@echo off
cd /d "%~dp0"
if not exist logs mkdir logs
"C:\Program Files\R\R-4.6.1\bin\Rscript.exe" collect_snapshot.R >> logs\collect.log 2>&1
