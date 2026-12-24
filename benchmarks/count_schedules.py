#!/usr/bin/env python3
"""Count the different schedules and the end states of small programs.

This checks the library by other means. It shares no code with it, and goes
through every order in which the threads of a program can run.

A thread is a generator that yields one operation at a time. What it knows
about Pharo is how processes of one priority take turns:

- the processes that can run stand in a line, and the first one runs;
- it can be interrupted when a method begins (`call`), and nowhere else. It
  then goes to the end of the line. So the one behind the next one only gets
  the turn after the next one has run up to its own next call;
- reading a variable is no call: `self x` only answers it. `self x: 3` is one;
- a semaphore wakes the process that waits longest, which goes to the end of
  the line.

Two schedules are the same when each read finds the value of the same write,
and the writes of each variable come in the same order. An assertion that
fails sets the variable `failed`, so that each schedule goes on to its end.

    python3 benchmarks/count_schedules.py

ILCountTest, in the package Interleavings-Benchmarks, expects the same numbers
from the library.
"""

# Operations

def call():
    return ("call",)


def read(variable):
    return ("read", variable)


def write(variable, value):
    return ("write", variable, value)


def wait(semaphore):
    return ("wait", semaphore)


def signal(semaphore):
    return ("signal", semaphore)


def fork(thread):
    return ("fork", thread)


# Messages that Pharo sends for them

def put(variable, value):
    """self x: value"""
    yield call()
    yield write(variable, value)


def lock(mutex):
    yield call()
    yield wait(mutex)


def unlock(mutex):
    yield call()
    yield signal(mutex)


def check(condition):
    yield call()
    if not condition:
        yield write("failed", True)


def in_parallel(bodies):
    """The main thread of a program: `bodies inParallel`"""
    done = "done"

    def thread(body):
        def wrapped():
            for _ in range(3):  # the block of the process, of ensure:, and the body
                yield call()
            yield from body()
            yield call()
            yield signal(done)
        return wrapped

    def main():
        for body in bodies:
            for _ in range(3):  # Pharo has more calls here, none is seen by others
                yield call()
            yield fork(thread(body))
        for _ in bodies:
            yield wait(done)

    return main


def explore(main, variables, semaphores):
    """Answer the set of different schedules and the set of end states."""
    variables = {**variables, "failed": False}
    names = sorted(variables)
    signals = {"done": 0, **semaphores}
    semaphore_names = sorted(signals)
    schedules, ends, seen = set(), set(), set()

    begin = ("begin", 0)
    values = {(name, begin): value for name, value in variables.items()}

    # A state: for each thread its generator function and what its operations
    # answered; the writes of each variable; the signals and the waiting
    # threads of each semaphore; the line.
    start = (
        ((main, ()),),
        tuple((begin,) for _ in names),
        tuple(signals[name] for name in semaphore_names),
        tuple(() for _ in semaphore_names),
        (0,),
    )
    pending = [start]

    def run_first(state):
        """Let the first of the line go on up to its next call."""
        threads, orders, counts, queues, line = state
        threads, orders = list(threads), list(orders)
        counts, queues, line = list(counts), list(queues), list(line)
        me = line[0]
        body, history = threads[me]
        history = list(history)
        generator = body()

        def answer_of(result):
            return None if result is None else values[result]

        operation = next(generator, None)
        for result in history:
            operation = resume(generator, answer_of(result))
        moved = False
        while operation is not None:
            kind = operation[0]
            result = None
            blocked = False
            if kind == "call":
                if moved:
                    break
            elif kind == "read":
                result = (operation[1], orders[names.index(operation[1])][-1])
            elif kind == "write":
                identity = (me, len(history))
                orders[names.index(operation[1])] += (identity,)
                values[operation[1], identity] = operation[2]
            elif kind == "fork":
                line.append(len(threads))
                threads.append((operation[1], ()))
            else:
                index = semaphore_names.index(operation[1])
                if kind == "signal":
                    if queues[index]:
                        line.append(queues[index][0])
                        queues[index] = queues[index][1:]
                    else:
                        counts[index] += 1
                elif counts[index]:
                    counts[index] -= 1
                else:
                    queues[index] += (me,)
                    blocked = True
            moved = True
            history.append(result)
            threads[me] = (body, tuple(history))
            if blocked:
                line.pop(0)
                break
            operation = resume(generator, answer_of(result))
        else:
            line.pop(0)
        return tuple(threads), tuple(orders), tuple(counts), tuple(queues), tuple(line)

    while pending:
        state = pending.pop()
        # Bodies are the same objects in all states, so they need no place here
        key = (tuple(history for _, history in state[0]),) + state[1:]
        if key in seen:
            continue
        seen.add(key)
        threads, orders, _, queues, line = state
        if not line:
            reads = tuple(tuple(r for r in h if r) for _, h in threads)
            schedules.add((reads, orders))
            if any(queues):
                ends.add("deadlock")
            else:
                ends.add(tuple(
                    values[name, order[-1]] for name, order in zip(names, orders)))
            continue
        after = run_first(state)
        pending.append(after)
        if after[4] and after[4][0] == line[0]:
            turned = after[4][1:] + after[4][:1]
            pending.append(after[:4] + (turned,))
    return schedules, ends


def resume(generator, answer):
    try:
        return generator.send(answer)
    except StopIteration:
        return None


# Programs. Each one answers its main thread, its variables, and the signals
# its semaphores begin with. A mutex is a semaphore with one signal.

def add(variable, amount):
    """self x: self x + amount"""
    value = yield read(variable)
    yield from put(variable, value + amount)


def counter(threads, turns=1):
    """Some threads add 1 to a number, without a lock."""
    def body():
        for _ in range(turns):
            yield call()
            yield from add("n", 1)
    return in_parallel([body] * threads), {"n": 0}, {}


def account(right):
    x, y, z = 1, 2, 4

    def checker():
        yield from lock("m")
        if (yield read("deposited")) and (yield read("withdrawn")):
            balance = yield read("balance")
            yield from check(balance == (x + y - z if right else x - y - z))
        yield from unlock("m")

    def deposit():
        yield from lock("m")
        yield from add("balance", y)
        yield from put("deposited", True)
        yield from unlock("m")

    def withdraw():
        yield from lock("m")
        yield from add("balance", -z)
        yield from put("withdrawn", True)
        yield from unlock("m")

    variables = {"balance": x, "deposited": False, "withdrawn": False}
    return in_parallel([checker, deposit, withdraw]), variables, {"m": 1}


def bluetooth(right):
    def count(amount):
        yield call()
        yield from lock("atomic")
        pending = (yield read("pending")) + amount
        yield from put("pending", pending)
        yield from unlock("atomic")
        return pending

    def end_work():
        yield call()
        if (yield from count(-1)) == 0:
            yield from put("event", True)

    def stop():
        yield call()
        yield call()
        yield from put("stopping", True)
        yield from end_work()
        if (yield read("event")):
            yield from put("stopped", True)
        yield signal("done")

    def main():
        yield call()
        yield fork(stop)
        yield call()
        yield call()
        yield call()
        if right:
            yield from count(1)
            begun = not (yield read("stopping"))
        else:
            begun = not (yield read("stopping"))
            if begun:
                yield from count(1)
        if begun:
            yield from check(not (yield read("stopped")))
        yield from end_work()
        yield wait("done")

    variables = {"pending": 1, "stopping": False, "event": False, "stopped": False}
    return main, variables, {"atomic": 1}


def deadlock(right):
    def thread(amount, first, second):
        def body():
            yield call()
            yield from lock(first)
            yield from lock(second)
            yield from add("counter", amount)
            yield from unlock(second)
            yield from unlock(first)
        return body

    other = thread(-1, "a", "b") if right else thread(-1, "b", "a")
    main = in_parallel([thread(1, "a", "b"), other])
    return main, {"counter": 1}, {"a": 1, "b": 1}


def lazy(right):
    def adder(amount):
        def body():
            yield call()
            yield from lock("m")
            yield from add("data", amount)
            yield from unlock("m")
        return body

    def look():
        yield call()
        yield from lock("m")
        if (yield read("data")) >= 3:
            yield from check(right)
        yield from unlock("m")

    bodies = [look, adder(1), adder(2)] if right else [adder(1), adder(2), look]
    return in_parallel(bodies), {"data": 0}, {"m": 1}


def reorder(setters, right):
    def locked(body):
        def with_lock():
            yield from lock("m")
            yield from body()
            yield from unlock("m")
        return with_lock if right else body

    def set_both():
        yield call()
        yield from put("a", 1)
        yield from put("b", -1)

    def look():
        yield call()
        fine = (yield read("a")) == 0 and (yield read("b")) == 0
        if not fine:
            fine = (yield read("a")) == 1 and (yield read("b")) == -1
        yield from check(fine)

    main = in_parallel([locked(set_both)] * setters + [locked(look)])
    return main, {"a": 0, "b": 0}, {"m": 1}


def stateful():
    def thread(first, second):
        def body():
            yield call()
            for variable, amount in (("data1", first), ("data2", second)):
                yield from lock("m")
                yield from add(variable, amount)
                yield from unlock("m")
        return body

    main = in_parallel([thread(1, 1), thread(5, -6)])
    return main, {"data1": 10, "data2": 10}, {"m": 1}


def token_ring(right):
    def copy(source, target, flag, change, before=None, after=None):
        def body():
            if right and before:
                yield wait(before)
            yield call()
            yield from lock("atomic")
            yield from put(target, change((yield read(source))))
            yield from put(flag, True)
            yield from unlock("atomic")
            if right and after:
                yield signal(after)
        return body

    def look():
        yield call()
        yield from lock("atomic")
        if (yield read("f1")) and (yield read("f2")) and (yield read("f3")):
            equal = (yield read("x1")) == (yield read("x2"))
            equal = equal and (yield read("x2")) == (yield read("x3"))
            yield from check(equal)
        yield from unlock("atomic")

    main = in_parallel([
        copy("x3", "x1", "f1", lambda x: (x + 1) % 4, after="first"),
        copy("x1", "x2", "f2", lambda x: x, before="first", after="second"),
        copy("x2", "x3", "f3", lambda x: x, before="second"),
        look,
    ])
    variables = {"x1": 1, "x2": 2, "x3": 1, "f1": False, "f2": False, "f3": False}
    return main, variables, {"atomic": 1, "first": 0, "second": 0}


def two_stage(right):
    def writer():
        yield call()
        yield from lock("m1")
        if right:
            yield from lock("m2")
        yield from put("data1", 1)
        if not right:
            yield from unlock("m1")
            yield from lock("m2")
        yield from put("data2", (yield read("data1")) + 1)
        yield from unlock("m2")
        if right:
            yield from unlock("m1")

    def reader():
        yield call()
        yield from lock("m1")
        if right:
            yield from lock("m2")
            seen1 = yield read("data1")
            seen2 = yield read("data2")
            yield from unlock("m2")
            yield from unlock("m1")
            if seen1 == 0:
                return
        else:
            if (yield read("data1")) == 0:
                yield from unlock("m1")
                return
            seen1 = yield read("data1")
            yield from unlock("m1")
            yield from lock("m2")
            seen2 = yield read("data2")
            yield from unlock("m2")
        yield from check(seen2 == seen1 + 1)

    main = in_parallel([writer, reader])
    return main, {"data1": 0, "data2": 0}, {"m1": 1, "m2": 1}


PROGRAMS = [
    ("counter, 2 threads", counter(2)),
    ("counter, 3 threads", counter(3)),
    ("counter, 2 threads twice", counter(2, 2)),
    ("account_bad", account(False)),
    ("account_ok", account(True)),
    ("bluetooth_driver_bad", bluetooth(False)),
    ("bluetooth_driver corrected", bluetooth(True)),
    ("deadlock01_bad", deadlock(False)),
    ("deadlock01 corrected", deadlock(True)),
    ("lazy01_bad", lazy(False)),
    ("lazy01_ok", lazy(True)),
    ("reorder_3_bad", reorder(2, False)),
    ("reorder_3 corrected", reorder(2, True)),
    ("stateful01_ok", stateful()),
    ("token_ring_bad", token_ring(False)),
    ("token_ring corrected", token_ring(True)),
    ("twostage_bad", two_stage(False)),
    ("twostage corrected", two_stage(True)),
]


def main():
    print(f"{'program':28}{'schedules':>10}{'end states':>12}")
    for name, program in PROGRAMS:
        schedules, ends = explore(*program)
        print(f"{name:28}{len(schedules):>10}{len(ends):>12}")


if __name__ == "__main__":
    main()
