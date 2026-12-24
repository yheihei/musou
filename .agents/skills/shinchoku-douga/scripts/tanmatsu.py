"""録る前後に、Studio の端末の模擬を切り替える。python3 -B tanmatsu.py on|off

on にしないと 1456x688 で録れ、前の素材と縦横がずれる。off は既定に戻し、端末名と画質（ふだんは default・Level21）を出す。
Edit でなければ何もしない。on の成功は「true nil 1366, 768」。
"""
import sys
import os
exec(open(os.path.expanduser("~/musou-work/qa/r-1225x/cap.py")).read())
s=state(); print(s[:40])
if ARGV[-1]=="on" and "Mode: Edit" in s: print(dev("average_windows"))
if ARGV[-1]=="off" and "Mode: Edit" in s: print(elua('''local S=game:GetService("StudioDeviceSimulatorService") pcall(function() S:StopSimulationAsync() end) task.wait(1) local _,d=pcall(function() return S:GetDeviceAsync() end) return tostring(d).." "..tostring(settings().Rendering.QualityLevel)'''))
