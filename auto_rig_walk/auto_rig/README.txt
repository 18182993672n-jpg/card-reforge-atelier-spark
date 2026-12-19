# image — GameImageToolkit Auto Rig

Files:
- image.png — source sprite
- image.json + image.atlas — Spine 3.8-style skeleton (mesh + weights + baked animations)
- image.tscn — Godot 4 Skeleton2D + Polygon2D (put the folder under res://auto_rig/)
- image.rig.json — reopen alone in GameImageToolkit (PNG is embedded)
- image.preview.gif — in-browser animation preview

Godot: copy auto_rig/ next to your project, select the PNG (Filter = Nearest for pixel art), then open the .tscn.
Character origin is the image center; Skeleton2D and Polygon2D share that space so bind pose lines up.
The scene includes Skeleton2D, weighted Polygon2D nodes (one per separated part), and an AnimationPlayer. Walk keys are baked with foot IK so planted feet survive without runtime constraints.
Spine: 3.8-style mesh (hull + edges). Limbs that were only stuck on by a narrow bridge export as extra slots. Walk (and other foot-IK clips) is baked into rotate tracks so it matches the editor preview.
Two-bone IK constraints are included with mix 0 — turn mix up in Spine if you want live IK instead of the baked walk. Official Spine Editor may still re-import weights.

Everything was generated locally in the browser. No files were uploaded.
