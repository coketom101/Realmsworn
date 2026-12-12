"""Find which lambda logs "Lambda capture at index N was freed" (an engine error with no script backtrace).

The engine prints that error when a tween, timer or signal calls a lambda after a node it captured was freed,
before the lambda's body runs. This tool instruments a COPY of the game (never the real tree): every lambda in
src/ui first checks a flag that the monkey's error catcher sets on that error, and the first lambda to run after it
prints "LT CULPRIT <file>:<line>" (lines of the copy, which shift a little from the instrumentation).

    git worktree add /tmp/lt HEAD && cp -r .godot /tmp/lt/
    python tools/lambda_trace.py /tmp/lt
    cd /tmp/lt && xvfb-run -a godot --path . --audio-driver Dummy -s tools/monkey.gd -- steps=400 seed=5 | grep "LT CULPRIT"

Fix the lambda by holding the node weakly (weakref) or by binding it (Callable.bind), not with is_instance_valid
in the body: the error is logged before the body runs.
"""
import glob
import os
import re
import sys

HELPER = '''extends RefCounted
static func p(tag):
	if Engine.has_meta("lt_want"):
		Engine.remove_meta("lt_want")
		print("LT CULPRIT " + tag)
	return true
'''
LAMBDA = re.compile(r'func\(([^)]*)\)(\s*->\s*\w+)?:(.*)$')


def instrument(path, rel):
	lines = open(path).read().split("\n")
	out = []
	count = 0
	for i, line in enumerate(lines):
		m = LAMBDA.search(line)
		stripped = line.lstrip()
		if m is None or stripped.startswith("func ") or stripped.startswith("#") or line[:m.start()].count('"') % 2:
			out.append(line)
			continue
		probe = 'preload("res://src/ui/lambda_trace_probe.gd").p("%s:%d")' % (rel, i + 1)
		rest = m.group(3)
		if rest.strip() == "":
			out.append(line)
			j = i + 1
			while j < len(lines) and lines[j].strip() == "":
				j += 1
			indent = re.match(r'\s*', lines[j]).group(0) if j < len(lines) else "\t"
			out.append(indent + probe)
		else:
			out.append(line[:m.start(3)] + " " + probe + "; " + rest.lstrip())
		count += 1
	open(path, "w").write("\n".join(out))
	return count


def main():
	if len(sys.argv) != 2:
		sys.exit(__doc__)
	root = os.path.abspath(sys.argv[1])
	if os.path.abspath(os.path.dirname(os.path.dirname(__file__))) == root:
		sys.exit("refusing to instrument the real tree: pass a copy (git worktree)")
	count = 0
	for path in glob.glob(os.path.join(root, "src/ui/**/*.gd"), recursive=True):
		count += instrument(path, os.path.relpath(path, root))
	open(os.path.join(root, "src/ui/lambda_trace_probe.gd"), "w").write(HELPER)
	monkey = os.path.join(root, "tools/monkey.gd")
	text = open(monkey).read()
	anchor = '\t\terrors.append({"text": text, "trace": trace})'
	if anchor not in text:
		sys.exit("monkey.gd error catcher changed: update lambda_trace.py")
	text = text.replace(anchor, anchor + '\n\t\tif text.find("Lambda capture") >= 0:\n\t\t\tEngine.set_meta("lt_want", true)', 1)
	open(monkey, "w").write(text)
	print("instrumented %d lambdas in %s" % (count, root))


if __name__ == "__main__":
	main()
