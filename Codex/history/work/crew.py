import subprocess,pathlib,sys
n=sys.argv[1]
w=pathlib.Path('work').resolve()
p=(w/(n+'.txt')).read_text(encoding='utf-8')+'\nOverride: the shell is unavailable. Do not run tools or commands, just output the entire GDScript source file ONLY without markdown as final answer. I will save and test it. Keep within 6500 tokens.'
with open(w/(n+'2.log'),'wb') as log:
 subprocess.run(['codex-work.cmd','exec','-m','gpt-6.2-sol','-c','model_reasoning_effort=high','--skip-git-repo-check','-s','read-only','-o',str(w/(n+'.out')),'Follow the attached art brief below. Return raw code only.'],cwd='outputs/Ember',input=p.encode(),stdout=log,stderr=log)
