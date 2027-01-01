# Changelog

## Unreleased

- Run a test under chosen schedules of its processes: first all schedules in the
  order of their number of switches, then random ones with a seed. The report
  says what was covered.
- Follow the rules by which Pharo switches processes, with priorities,
  semaphores, `Mutex`, `Monitor`, shared queues, delays, deadlines, `terminate`,
  `suspend` and exceptions from another process. A delay takes no time.
- Skip the schedules that end as one that was tried before.
- Terminate a process at each of its steps, and check what is left.
- Report failed assertions, errors in any process, deadlocks with who waits for
  whom, runs that never end, and processes that are left behind.
- Make the failing schedule as short as possible, tell it line by line, and
  write it as a test.
- Replay a schedule, debug it just before the step that breaks the test, and
  confirm it with real processes.
- `assertInterleavings:` and `assertTermination:then:` for SUnit, and the class
  `InterleavingTestCase`.
- Stop with the name of the method when a test leaves what the library controls.
- Put back every object of the image that a run changes.
- Pharo 13, 14 and 15.
- Fix an error that stopped a search or a replay when a process only read again what
  it knew before.
- Find failures that need a switch after a process read known values many times, did
  something else, and gave its turn away at once.
