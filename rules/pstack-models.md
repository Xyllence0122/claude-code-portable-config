# pstack model configuration. One line per role. Delete a line to fall back to the skill default.
# `inherit-parent` or `auto` as a value: the role runs on the parent chat model (omit Agent `model`). Alias entries in a panel list still count toward its fan-out.
# defaults: 3
# budget: medium (high)
# Fable may require separate usage credits, so Sonnet is used for the lower-cost panel seat.
# When no Gemini seat is available, `inherit-parent` is the adapter fallback.
feature, refactoring: opus high
bug-fix: opus high
perf-issue: opus high
hillclimb: opus high
judgment and prose: opus high
arena runners: sonnet medium, opus medium, inherit-parent
arena cross-judge pool: opus medium, inherit-parent
swarm workers: opus medium
interrogate reviewers: sonnet medium, opus medium, inherit-parent
