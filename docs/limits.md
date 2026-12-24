# Limits

## A test that leaves the image

The library runs the bytecodes of the test itself, and does the work of most
primitives. It knows nothing about the others: files, sockets, calls to C,
BitBlt, `allInstances`, or changing a method. The first such call ends the check:

```
InterleavingLimit: File class>>#exists: calls File class>>#primExists:, which is
primitiveFileExists of FileAttributesPlugin. The library cannot control what it does
```

Nothing was checked then, and this is not the same as "no failure".

What to do:

- Give the test a stand-in: `FileSystem memory`, or an object with the messages
  the code sends to its C library.
- When a plugin only computes something, allow it:
  `InterleavingExplorer new allowModule: 'MyPlugin'`. Each call is then one step.
  What it writes in the receiver and the arguments of the call is put back, also
  in the strings and arrays of numbers that they hold. What it writes in other
  objects, or does outside of the image, happens in each run and stays.

## Time

- A delay takes no time. It may expire at every step, also before processes
  that still have work. A computer that is busy can do the same.
- So a test with a deadline must accept that the deadline expires.
- The clock begins at 1 January 2000 in each run, and moves when a delay expires.
- How long code takes is not known.

## Randomness

`Random new` and `UUID new` give the same values in each run. A generator that
was made before the test goes on from the same place in each run.

## The other processes of the image

- The library assumes that the processes of the test are the only ones of their
  priority. A process of the same priority that is not part of the test could add
  switches.
- A semaphore that such a process should signal is never signalled. The report
  says "deadlock", and `report confirm` does not confirm it.
- A test cannot use a process that it did not make. An `InterleavingLimit` says so.
- While one run is made, no other process of the image goes on. They all go on
  between two runs, which are short. A test that never ends stops them for longer,
  until `maxSteps:` is reached.

## Tests that would freeze Pharo

Some mistakes can make the virtual machine itself go round for ever:

- A process is resumed while it is in a list already. The virtual machine puts it
  into a list once more. Other processes of the list can then be lost, or the
  list becomes a circle.
- Two processes terminate a third one at the same time. The contexts of the third
  one can then become a circle.

A run does what the virtual machine does. The report then names the processes
that were lost, or says that Pharo would freeze.

## What a run changes

Everything a run writes in the image is put back when it is over, also in class
variables, and also whether an object is read-only or pinned in memory. The only
exception is a module that you allowed, when it writes
[somewhere else](#a-test-that-leaves-the-image).

So objects that the run made are empty afterwards. Print or compare them inside
of the block, and answer a number, a boolean or a symbol that exists.

Two things are different: `report debug` puts the objects back when the debugger
is closed, and [`report confirm`](reports.md#confirm-it-with-real-processes)
puts nothing back.

The Transcript shows nothing during a run.

## The schedules

- The number of schedules grows very fast with the processes and the steps. For
  many tests only those with one or two switches can all be tried. Most known
  bugs need no more.
- After 100,000 steps of one turn, a process has to give its turn away, as the
  timer of Pharo would make it do sooner or later.
- The library interrupts a process before a method begins, as the interpreter of
  Pharo does. The compiled code of the virtual machine (JIT) does this at fewer
  places: a method that only sets a variable, such as `contents: x`, is one that
  it may not interrupt once it is compiled. Do not count on it.
- A `Mutex` that three or more processes use often has more schedules than can be
  tried in a few seconds. Two schedules that only differ in who takes the lock
  first do not end in the same way for the library.
