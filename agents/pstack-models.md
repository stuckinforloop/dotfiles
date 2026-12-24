# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit the subagent `model` and spawn a general-purpose subagent). Alias entries in a panel list still count toward its fan-out.
# Each real value (such as `Gemini Neon (XHigh)`) is the exact `Model` argument for `invoke_subagent`. Pass it directly on every spawn.
# defaults: 3
# budget: large (xhigh)
feature, refactoring: inherit-parent
bug-fix: inherit-parent
perf-issue: inherit-parent
hillclimb: inherit-parent
judgment and prose: inherit-parent
arena runners: inherit-parent, inherit-parent, Gemini Neon (XHigh)
arena cross-judge pool: inherit-parent, Gemini Neon (XHigh)
swarm workers: inherit-parent
interrogate reviewers: inherit-parent, inherit-parent, Gemini Neon (XHigh)
