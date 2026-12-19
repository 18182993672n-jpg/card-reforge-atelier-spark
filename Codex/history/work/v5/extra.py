import json,subprocess,pathlib,concurrent.futures,sys
w=pathlib.Path("work/v5").resolve()
tasks=json.loads((w/"extra.json").read_text("utf8"))
def generate(n):
 path={'folk':w.parent/'ref.jpg','beast':w.parent/'ref.jpg','brass':pathlib.Path("./local-inputs/input-0dfc6df2.png")}.get(n,pathlib.Path("./local-inputs/input-9351711e.png"))
 task="""You are the company game's lead execution artist and programmer. Implement this brief. The shell is unavailable. Do not run commands or use any tools. Return an entire complete GDScript 4.3 source file only with no markdown. Use extends RefCounted, no class_name, use = not :=, indent with tabs, avoid semicolons. No dependencies, no assets. Max 8500 tokens. Follow art constraints closely. """+tasks[n]
 with (w/(n+'.log')).open('wb') as log:
  cmd=['codex-work.cmd','exec','-m','gpt-6.2-sol','-c','model_reasoning_effort=high','--skip-git-repo-check','-s','read-only','-o',str(w/(n+'.out'))]
  if 'plain' not in sys.argv:cmd+=['-i',str(path)]
  subprocess.run(cmd+['Follow the following design brief exactly and deliver source only.'],cwd='outputs/Dusk',input=task.encode(),stdout=log,stderr=log)
with concurrent.futures.ThreadPoolExecutor(5) as pool:list(pool.map(generate,[x for x in sys.argv if x in tasks] or list(tasks)))

