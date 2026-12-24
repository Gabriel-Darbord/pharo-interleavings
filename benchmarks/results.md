# Results

One run of [the benchmarks](README.md), with Pharo 14 on an arm64 computer. The numbers of
schedules are the same in every run, as long as no time limit is reached. The times,
and what the real processes do, are not.

- All 33 bugs are found, with 1 to 768 schedules, and real processes confirm each of
  them at the first try.
- With the same time, random waiting misses 3 of them, and plain repetition misses 21:
  all those that need a switch at a place where no process waits or yields.
- The 41 versions without a bug give no failure. All schedules of 13 of them are covered.

## Programs with a bug

- `Switches` counts the switches of the schedule that is reported.
- `found at 4` means that the fourth try failed.
- `Random schedules only` is the number of schedules that the random part needs when it
  runs alone. It misses 2 of the bugs, so both parts are needed.

| Program | Failure | Schedules | Time (ms) | Switches | Confirmed at try | Same time (s) | Random waiting | Plain repetition | Random schedules only | Their switches, before and after shortening |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- | --- | ---: | --- |
| InterlockedWorkStealQueue | assertion | 71 | 36 | 2 | 1 | 1.0 | not found in 20 | not found in 363 | 117 | 4 to 3 |
| InterlockedWorkStealQueueWithState | error | 640 | 1705 | 2 | 1 | 1.7 | found at 2 | not found in 607 | 2 | 17 to 5 |
| StateWorkStealQueue | error | 768 | 2191 | 2 | 1 | 2.2 | found at 1 | not found in 785 | 2 | 17 to 5 |
| WorkStealQueue | assertion | 71 | 34 | 2 | 1 | 1.0 | not found in 18 | not found in 358 | 9 | 4 to 2 |
| account_bad | assertion | 4 | 4 | 1 | 1 | 1.0 | found at 4 | not found in 366 | 5 | 2 to 1 |
| arithmetic_prog_bad | assertion | 1 | 2 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 4 to 0 |
| bluetooth_driver_bad | assertion | 4 | 2 | 1 | 1 | 1.0 | found at 1 | not found in 357 | 8 | 1 to 1 |
| carter01_bad | deadlock | 9 | 9 | 1 | 1 | 1.0 | found at 1 | not found in 361 | 2 | 9 to 3 |
| circular_buffer_bad | assertion | 7 | 6 | 1 | 1 | 1.0 | found at 2 | not found in 360 | 2 | 5 to 2 |
| deadlock01_bad | deadlock | 5 | 3 | 1 | 1 | 1.0 | found at 1 | not found in 363 | 2 | 3 to 1 |
| din_phil2_sat | assertion | 1 | 2 | 0 | 1 | 1.0 | found at 2 | found at 1 | 1 | 2 to 0 |
| din_phil3_sat | assertion | 1 | 1 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 3 to 0 |
| din_phil4_sat | assertion | 1 | 2 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 3 to 0 |
| din_phil5_sat | assertion | 1 | 3 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 4 to 0 |
| din_phil6_sat | assertion | 1 | 2 | 0 | 1 | 1.0 | found at 2 | found at 1 | 1 | 5 to 0 |
| din_phil7_sat | assertion | 1 | 3 | 0 | 1 | 1.0 | found at 3 | found at 1 | 1 | 6 to 0 |
| fsbench_bad | assertion | 1 | 10 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 23 to 0 |
| lazy01_bad | assertion | 1 | 2 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 3 to 0 |
| phase01_bad | deadlock | 1 | 1 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 2 to 0 |
| queue_bad | assertion | 5 | 8 | 1 | 1 | 1.0 | found at 1 | not found in 349 | 2 | 8 to 2 |
| reorder_10_bad | assertion | 30 | 66 | 1 | 1 | 1.0 | found at 17 | not found in 353 | not found in 5000 |  |
| reorder_20_bad | assertion | 51 | 214 | 1 | 1 | 1.0 | found at 7 | not found in 347 | 487 | 5 to 1 |
| reorder_3_bad | assertion | 9 | 7 | 1 | 1 | 1.0 | found at 10 | not found in 359 | 56 | 5 to 1 |
| reorder_4_bad | assertion | 12 | 12 | 1 | 1 | 1.0 | found at 9 | not found in 356 | 359 | 2 to 2 |
| reorder_5_bad | assertion | 15 | 15 | 1 | 1 | 1.0 | found at 1 | not found in 362 | 681 | 2 to 2 |
| stack_bad | assertion | 6 | 7 | 1 | 1 | 1.0 | found at 1 | not found in 353 | 5 | 3 to 3 |
| sync01_bad | deadlock | 1 | 4 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 3 to 0 |
| sync02_bad | deadlock | 1 | 2 | 0 | 1 | 1.0 | found at 1 | found at 1 | 1 | 3 to 0 |
| token_ring_bad | assertion | 3 | 4 | 1 | 1 | 1.0 | found at 1 | not found in 360 | 11 | 6 to 2 |
| twostage_100_bad | assertion | 498 | 17767 | 1 | 1 | 17.8 | not found in 104 | not found in 5954 | not found in 5000 |  |
| twostage_bad | assertion | 6 | 10 | 1 | 1 | 1.0 | found at 25 | not found in 352 | 23 | 4 to 3 |
| wronglock_3_bad | assertion | 13 | 15 | 1 | 1 | 1.0 | found at 8 | not found in 349 | 2 | 4 to 3 |
| wronglock_bad | assertion | 25 | 46 | 1 | 1 | 1.0 | found at 10 | not found in 352 | 4 | 8 to 1 |

## Shorter schedules

The first part of the exploration tries the schedules with the fewest switches first, so what
it finds cannot be made shorter by much. Failures of the random part can: over the 31
programs where it finds the bug alone, the schedules have 170 switches together when they
are found and 43 after shortening, so 5.5 and 1.4 on average. The last column above has
the numbers of each program.

## Versions without a bug

`ours` marks a correction that SCTBench does not have. Each program had 10 seconds.

| Program | Corrected version | Failure | Covered | Schedules | Time (ms) | Schedules per second |
| --- | --- | --- | --- | ---: | ---: | ---: |
| InterlockedWorkStealQueue | ours | none | all schedules with at most 2 switches and 5000 random schedules with seed 1 | 10000 | 5635 | 1775 |
| InterlockedWorkStealQueueWithState | ours | none | all schedules with at most 2 switches and 1858 random schedules with seed 1 | 4450 | 10000 | 445 |
| StateWorkStealQueue | ours | none | all schedules with at most 1 switch and 1770 random schedules with seed 1 | 4240 | 10003 | 424 |
| WorkStealQueue | ours | none | all schedules with at most 2 switches and 5000 random schedules with seed 1 | 10000 | 5718 | 1749 |
| account_bad | account_ok | none | all schedules | 68 | 33 | 2061 |
| arithmetic_prog_bad | arithmetic_prog_ok | none | all schedules with at most 5 switches and 5000 random schedules with seed 1 | 10000 | 5132 | 1949 |
| bluetooth_driver_bad | ours | none | all schedules | 39 | 8 | 4875 |
| carter01_bad | ours | none | all schedules with at most 3 switches and 5000 random schedules with seed 1 | 10000 | 7046 | 1419 |
| circular_buffer_bad | circular_buffer_ok | none | all schedules with at most 3 switches and 5000 random schedules with seed 1 | 10000 | 5217 | 1917 |
| deadlock01_bad | ours | none | all schedules | 114 | 34 | 3353 |
| din_phil2_sat | din_phil2_unsat | none | all schedules | 158 | 46 | 3435 |
| din_phil3_sat | din_phil3_unsat | none | all schedules | 4076 | 1817 | 2243 |
| din_phil4_sat | din_phil4_unsat | none | all schedules with at most 2 switches and 5000 random schedules with seed 1 | 10000 | 7939 | 1260 |
| din_phil5_sat | din_phil5_unsat | none | all schedules with at most 2 switches and 4964 random schedules with seed 1 | 9964 | 10000 | 996 |
| din_phil6_sat | din_phil6_unsat | none | all schedules with at most 1 switch and 4370 random schedules with seed 1 | 9370 | 10001 | 937 |
| din_phil7_sat | din_phil7_unsat | none | all schedules with at most 1 switch and 3170 random schedules with seed 1 | 7837 | 10001 | 784 |
| fanger01_ok | fanger01_ok | none | all schedules with at most 2 switches and 5000 random schedules with seed 1 | 10000 | 9621 | 1039 |
| fsbench_bad | fsbench_ok | none | the schedule without any switch and 878 random schedules with seed 1 | 1614 | 10002 | 161 |
| indexer_ok | indexer_ok | none | all schedules with at most 1 switch and 1251 random schedules with seed 1 | 2563 | 10002 | 256 |
| lazy01_bad | lazy01_ok | none | all schedules | 1913 | 891 | 2147 |
| micro_10_ok | micro_10_ok | none | the schedule without any switch and 720 random schedules with seed 1 | 1007 | 10003 | 101 |
| micro_2_ok | micro_2_ok | none | all schedules with at most 1 switch and 4846 random schedules with seed 1 | 7824 | 10000 | 782 |
| micro_3_ok | micro_3_ok | none | all schedules with at most 1 switch and 2780 random schedules with seed 1 | 4937 | 10001 | 494 |
| phase01_bad | phase01_ok | none | all schedules | 245 | 66 | 3712 |
| queue_bad | queue_ok | none | all schedules | 65 | 46 | 1413 |
| reorder_10_bad | ours | none | all schedules with at most 1 switch and 2403 random schedules with seed 1 | 5011 | 10000 | 501 |
| reorder_20_bad | ours | none | all schedules with at most 1 switch and 1210 random schedules with seed 1 | 2360 | 10003 | 236 |
| reorder_3_bad | ours | none | all schedules | 1812 | 884 | 2050 |
| reorder_4_bad | ours | none | all schedules with at most 3 switches and 5000 random schedules with seed 1 | 10000 | 7233 | 1383 |
| reorder_5_bad | ours | none | all schedules with at most 2 switches and 5000 random schedules with seed 1 | 10000 | 9608 | 1041 |
| stack_bad | stack_ok | none | all schedules with at most 2 switches and 5000 random schedules with seed 1 | 10000 | 6149 | 1626 |
| stateful01_ok | stateful01_ok | none | all schedules | 159 | 52 | 3058 |
| stateful06_ok | stateful06_ok | none | all schedules with at most 2 switches and 5000 random schedules with seed 1 | 10000 | 6882 | 1453 |
| stateful20_ok | stateful20_ok | none | all schedules with at most 1 switch and 5000 random schedules with seed 1 | 9718 | 9774 | 994 |
| sync01_bad | sync01_ok | none | all schedules | 57 | 16 | 3562 |
| sync02_bad | sync02_ok | none | all schedules with at most 2 switches and 5000 random schedules with seed 1 | 10000 | 8890 | 1125 |
| token_ring_bad | ours | none | all schedules | 189 | 93 | 2032 |
| twostage_100_bad | ours | none | the schedule without any switch and 236 random schedules with seed 1 | 347 | 10000 | 35 |
| twostage_bad | ours | none | all schedules | 110 | 33 | 3333 |
| wronglock_3_bad | ours | none | all schedules with at most 3 switches and 5000 random schedules with seed 1 | 10000 | 7255 | 1378 |
| wronglock_bad | ours | none | all schedules with at most 1 switch and 3225 random schedules with seed 1 | 6995 | 10001 | 699 |

## Replays

The schedule that was found and the shortest one, for each of the 33 programs, were
written to a file and replayed 100 times each in a new image, of Pharo 14 and of
Pharo 13. All 6600 replays of each image gave the failure that was expected.

## The same seed in other versions

For 32 programs and 2 seeds, 200 random schedules were compared between Pharo 13, 14
and 15. The switches and the outcomes are the same in all 64 cases.

## Ways to run one step at a time

3000 times `printString`, in milliseconds:

| Way | Time |
| --- | ---: |
| Pharo itself | 0.25 |
| This library | 40 |
| `Context class>>runSimulated:` | 169 |
| `Process>>step` | 205 |

How many places each way sees where a process could be interrupted, in one run:

| Test | Bytecodes | Places where Pharo can switch | Those left to decide |
| --- | ---: | ---: | ---: |
| two processes and an account | 4,694 | 609 | 10 |
| the same with a lock | 4,912 | 625 | 16 |
| five processes, five times each, with a lock | 13,759 | 1,614 | 140 |
| a block with a deadline | 5,089 | 618 | 0 |
| 300 times `printString` | 67,915 | 4,847 | 0 |

The last column leaves out the places where nothing that other processes use has changed,
so that a switch there gives no new result.
