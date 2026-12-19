from pathlib import Path
import sys,subprocess
import os
os.environ['PSModulePath']=os.environ['WINDIR']+r'\System32\WindowsPowerShell\v1.0\Modules'
os.environ['LANG']='en_US.UTF-8'
p=Path(__file__).resolve().parent
k=sys.argv[1]
prompt="You are the delegated execution programmer for an original Hi-bit top-down Godot 4.3 game. Do not invoke tools or shell. Return the COMPLETE GDScript source only, no markdown, extends RefCounted, tabs indentation, GDScript 4.3. Use = not := for all inferred types, avoid reserved words like seed, char, signal, pass, preload, match as variable names. No dependencies or assets; procedural drawing only. Keep it under 5500 tokens. "+(p/(k+'.txt')).read_text(encoding='utf8')
with (p/(k+'.log')).open('wb') as log:
 sys.exit(subprocess.run(['codex-work.cmd','exec','-m','gpt-6.2-sol','-c','model_reasoning_effort=high','--skip-git-repo-check','-s','read-only','-o',str(p/(k+'.out')),'Follow the following design brief exactly and deliver source only.'],input=prompt.encode(),cwd=p,stdout=log,stderr=log).returncode)
