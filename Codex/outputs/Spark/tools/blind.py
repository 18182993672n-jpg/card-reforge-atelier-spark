"""Build six silent, unlabeled trials from a recorded 0.14 run and local 0.13."""
import argparse
import json
import os
import subprocess
from pathlib import Path
import re

parser = argparse.ArgumentParser()
parser.add_argument("lantern", type=Path)
parser.add_argument("movie", type=Path)
parser.add_argument("capture", type=Path)
parser.add_argument("log", type=Path)
parser.add_argument("out", type=Path)
parser.add_argument("--godot", default="godot")
args = parser.parse_args()
out = args.out.resolve()
out.mkdir(exist_ok=True, parents=True)
base = Path(__file__).parent.parent
seeds = []
starts = []
for chapter, start, stop, seed in re.findall(r"ROOM (\d) frames=(\d+)\.\.(\d+) seed=(\d+)",args.log.read_text()):
    starts.append(int(start))
    seeds.append(int(seed))
    assert int(stop) - int(start) > 180
assert len(seeds) == 3
capture = args.capture.resolve()
for i in range(3):
    assert len(json.loads((capture/f"keys{i}.json").read_text())) >= 180
# Reuse the same blank, seed, input vectors and button times. 0.13 reads last frame's
# heading on dash, so trajectories can legitimately diverge after the first dodge.
pilot = (base/'tests/pilot.gd').read_text().split('func drive(')[0].split('extends RefCounted')[1]
script = capture/'baseline.gd'
script.write_text('extends SceneTree\n' + pilot + '\nconst SEEDS=' + str(seeds) + '''
func _init():
	call_deferred("record")
func record():
	for i in 3:
		var app=preload("res://main.gd").new()
		app.db=prepare(i,SEEDS[i])
		app.db.s.muted=true
		root.add_child(app)
		app.set_process(false)
		app.set_process_input(false)
		app.command("enter")
		var keys=JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SPARK_CAPTURE").path_join("keys%d.json"%i)))
		var dashes=0
		for j in 180:
			app.stick=Vector2(keys[j][0],keys[j][1])
			if j%12==0:app.trail.burst()
			if keys[j][2]>dashes:
				app.trail.dash()
				dashes=keys[j][2]
			app._process(STEP)
			await RenderingServer.frame_post_draw
		print("BASE ",i," ",app.trail.age," ",app.trail.dashes)
		if app.panel or app.trail.age<5.99:quit(1)
		app.free()
		await process_frame
	quit()
''')
avi = capture/'comparison.avi'
proc = subprocess.run([args.godot, "--resolution","1440x648","--fixed-fps","30","--write-movie",str(avi),"--script",str(script)],env=dict(os.environ,SPARK_CAPTURE=str(capture)),cwd=args.lantern, timeout=240, capture_output=True,text=True)
log=proc.stdout+proc.stderr
(capture/'baseline.log').write_text(log)
print(log[-1000:])
assert proc.returncode == 0 and log.count('BASE ')==3 and 'ERROR:' not in log
# No inter-room gap. Capture ends with one frame after removing the last room.
count=int(subprocess.check_output(['ffprobe','-v','error','-select_streams','v','-show_entries','stream=nb_frames','-of','csv=p=0',str(avi)]))
assert count in (540,541),count
for i in range(3):
    for current,letter in enumerate(["AB","BA","AB"][i]):
        source = args.movie if current else avi
        first = starts[i] if current else 180*i
        subprocess.run(["ffmpeg","-v","error","-y","-i",str(source),"-vf",f"trim=start_frame={first}:end_frame={first+180},setpts=PTS-STARTPTS","-an","-c:v","libx264","-pix_fmt","yuv420p","-crf","17","-preset","veryfast","-movflags","+faststart",str(out/f'{i+1}{letter}.mp4')],check=True)
