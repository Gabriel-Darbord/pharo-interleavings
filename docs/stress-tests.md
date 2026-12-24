# This or a stress test

A stress test runs the same code many times in Pharo itself, often with random
waits in it, and hopes for a bad order.

| | Interleavings | Stress test |
| --- | --- | --- |
| Who decides which process goes on | The library | The timer, and chance |
| The same failure again | Always, with the schedule | Perhaps |
| Can say that nothing is left to try | Yes, for small tests | No |
| Files, sockets, C, real time | No | Yes |
| Speed of the code under test | Much slower | Normal |
| Best size of a test | Two or three processes, a few messages each | As large as you like |

Pharo switches processes of the same priority only when one waits, yields, or
is interrupted by a more urgent one. So plain repetition finds nearly none of the
[known bugs](../benchmarks/results.md) that need an interruption. Random waits
find many of them, but only at the places where somebody put the waits.

Use Interleavings:

- for a lock, a queue, a cache, a pool, or a state that several processes change;
- for code that may be terminated, or that has a deadline;
- when a test fails now and then, and you know the few objects it is about.

Use a stress test:

- for code that calls C, or talks to a file or a socket;
- to see how a whole program behaves with real delays and much data;
- to find out which part deserves a small test here.

They go together. Write the small test with a stand-in for what is outside of the
image. `Interleavings-RealBugs` does this for ONNX Runtime: `ILNativeStandIn`
takes the place of the C library.
