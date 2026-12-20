"""Encode only viewport frames with their observed timing and optional in-game audio."""
import argparse
import subprocess
from pathlib import Path

parser = argparse.ArgumentParser()
parser.add_argument('capture',type=Path)
parser.add_argument('output',type=Path)
args=parser.parse_args()
cap=args.capture
times=[int(v) for v in (cap/'timestamps.txt').read_text().splitlines()]
playlist=cap/'clip.ffconcat'
with playlist.open('w') as f:
    print('ffconcat version 1.0',file=f)
    for index, timestamp in enumerate(times):
        print(f"file '{index:05}.jpg'",file=f)
        if index+1<len(times):
            print('duration', (times[index+1]-timestamp)/1000, file=f)
cmd=['ffmpeg','-hide_banner','-loglevel','error','-f','concat','-i',str(playlist)]
if (cap/'game.wav').exists():
    cmd.extend(['-sseof',str((times[0]-times[-1])/1000),'-i',str(cap/'game.wav'),'-c:a','aac','-b:a','96k'])
subprocess.run(cmd+['-vf','fps=20,scale=960:540:flags=lanczos','-c:v','libx264','-threads','3','-pix_fmt','yuv420p',
                    '-crf','26','-movflags','+faststart',str(args.output)],check=True)
