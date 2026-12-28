# Testing

How to check that a change hasn't broken anything (see [CONTRIBUTING.md](../CONTRIBUTING.md)):
the smoke test, which CI runs on every push; fast-forwarding a world through the years, for
what only long runs show; and the benchmark, for what a day costs.

## Smoke test

```sh
tools/godot.sh --headless --import
tools/run-checked.sh tools/godot.sh --headless --quit-after 9000 res://tests/smoke_test.tscn
```

`run-checked.sh` fails if Godot exits with an error code or prints an error. Godot can
log a script error and still exit successfully, so the exit code alone isn't enough.
The test writes its own settings file and save folder and removes them when it ends,
so your settings and saves are never touched.

[tests/smoke_test.gd](../tests/smoke_test.gd) goes through the menus, makes, saves and loads
worlds, and checks each of the simulation's systems: over 450 checks, each printed as it
passes, ending with "Smoke test passed." It also checks that the native core does exactly
what the GDScript does. Run it a second time on GDScript alone, which is how the game runs
wherever the native library is missing:

```sh
HEARTHWARD_NATIVE=off tools/run-checked.sh tools/godot.sh --headless --quit-after 9000 res://tests/smoke_test.tscn
```

CI runs it both ways on every push ([ci.md](ci.md)). To add a check, call `_check(condition, "what it shows")` in a `_check_…` function of the
test, and call that from its list at the top.

## Fast forward

```sh
tools/godot.sh --headless --script tools/fast_forward.gd -- --size medium --years 100
```

[tools/fast_forward.gd](../tools/fast_forward.gd) runs a world on without a window. It's
for seeing how a world develops over the years, and for finding bugs that only show in
long runs.
- Every few years it prints a line: the people, bands, villages, peoples, faiths, realms
  (and the biggest), wars, sickness, deaths by cause, and what a day cost. With
  `--chronicle` it prints the chronicle as it's written.
- At the end it counts the annals by kind, and the realms by how they fell. With
  `--annals` it prints the annals too.
- Once a year it checks the world's bookkeeping
  ([world/world_checks.gd](../world/world_checks.gd)), and prints any problem with the day
  it was found. For example, a town counting more people than it has, someone in a town
  that's gone, a store gone negative, or a party or war with a town that's gone. A
  problem means some rule changed one list and forgot another. The tool exits with 1 if
  it found any.
- A world runs the same way every time from the same seed, so a problem it finds can be
  found again, and fixed.

| Option         | What it does                                                        |
| -------------- | ------------------------------------------------------------------- |
| `--years N`    | Years to run (50)                                                   |
| `--size S`     | A new world's size: `small`, `medium` or `large` (medium)           |
| `--seed N`     | A new world's seed (1234)                                           |
| `--load NAME`  | Fast-forward a saved world instead, by its name or id               |
| `--every N`    | Print a line every N years (10)                                     |
| `--chronicle`  | Print the chronicle as it's written                                 |
| `--annals`     | Print the annals at the end                                         |
| `--peoples`    | Add each people's numbers and the world's networks to each line, and print each people's ways at the end |
| `--no-check`   | Don't check the world's bookkeeping                                 |
| `--save`       | Save the world at the end, to load it from the main menu and look around |

### Comparing two versions

To see what a change does to how worlds go, run the old code and the new on from the same
saved world, a few years each: for example `--load NAME --years 10` in a copy of the
project at the last commit (a git worktree, say), and again in your own. A world runs the
same way every time, so the two differ only by the change. Both copies are the same project
to Godot, so they share the saved worlds.

Two long runs from a new world can't show a change of a few percent: they part ways within
their first century, and then have their wars, plagues and bad harvests at other times.
Harvests to the barns, for example, cut deaths from hunger by 11 to 24% over ten years from
the same worlds, while its 300-year runs moved by more than that on a change that only
broke ties differently (see [humans-plan.md](humans-plan.md), "Harvests to the barns").
To compare what a day costs, time the two the same way, alternating, one at a time.

## Benchmark

```sh
tools/godot.sh --headless res://tests/benchmark.tscn
```

The benchmark prints, for each map size, how long a world takes to make, get ready and
draw, and how many animals and people live on it. Then it runs the clock at 16×, a frame at a time
at 60 frames a second as the game does, and prints what a day costs, the simulation's
share of each frame on average and at worst, and the share of one CPU core it needs. Run
it before and after changing anything that runs every day or every frame, and compare
runs on the same machine. As of this version, on an Apple Silicon Mac:

| Map    | Animals | People | A day    | Per frame at 16× (worst) | One core at 16× | Making it |
| ------ | ------- | ------ | -------- | ------------------------ | --------------- | --------- |
| Small  | ~350    | ~75    | 1.2 ms   | 0.6 ms (2 ms)            | 4%              | 0.6 s     |
| Medium | ~1,390  | ~250   | 4.6 ms   | 2.5 ms (5 ms)            | 15%             | 2.7 s     |
| Large  | ~5,750  | ~980   | 19.1 ms  | 10.2 ms (24 ms)          | 63%             | 11.3 s    |

What a day costs grows with a world's people; [performance.md](performance.md) has
measurements over long runs, and how the simulation keeps its daily work small.
