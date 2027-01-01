"
I check that the explorer finds the bugs of small tests, says what it covered, and stays silent about tests that are right.
"
Class {
	#name : 'InterleavingExplorerTest',
	#superclass : 'TestCase',
	#category : 'Interleavings-Tests-Core',
	#package : 'Interleavings-Tests',
	#tag : 'Core'
}

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> assert: aBlock failsAfterSwitches: count [
	"The search finds that aBlock can answer false, with a schedule of count switches"

	| report |
	report := InterleavingExplorer new check: aBlock.
	self assert: report hasFailed.
	self assert: report failure kind equals: #assertion.
	self assert: report schedule size equals: count
]

{ #category : 'tests' }
InterleavingExplorerTest >> countAll: aBlock [
	| report |
	report := InterleavingExplorer new
		          goOnAfterFailures;
		          randomSchedules: 0;
		          timeLimit: 60 seconds;
		          check: aBlock.
	self assert: report coverage equals: 'all schedules'.
	^ report differentSchedules
]

{ #category : 'tests' }
InterleavingExplorerTest >> deposit: count [
	"Answer a test with count processes that use an account at the same time"

	^ [
	  | account |
	  account := ILAccountExample new.
	  ((1 to: count) collect: [ :each | [ account deposit: 1 ] ]) inParallel.
	  account balance = count ]
]

{ #category : 'tests' }
InterleavingExplorerTest >> depositSafely [
	^ [
	  | account |
	  account := ILAccountExample new.
	  { [ account depositSafely: 1 ]. [ account depositSafely: 1 ] } inParallel.
	  account balance = 2 ]
]

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> rereading: aBlock [
	"Answer a test where a process reads a flag and gives its turn away at once. When the main process is interrupted before each of its two steps, the other one goes on with aBlock, and has only known values to read. The answer of aBlock is that of the test"

	^ [
		  | flag done answer |
		  flag := false.
		  done := Semaphore new.
		  [
			  flag ifFalse: [ Processor yield ].
			  answer := aBlock value: [ flag ].
			  done signal ] fork.
		  1 to: 2 do: [ :each |  ].
		  flag := true.
		  done wait.
		  answer ]
]

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> rereadingThen: aBlock [
	"Answer a test where a process reads a flag many times, and then evaluates aBlock with a number that the main process writes. It fails only when the process is interrupted in its last loop, after the first turn"

	^ [
		  | flag number done misses |
		  flag := false.
		  number := misses := 0.
		  done := Semaphore new.
		  [
			  1 to: 35 do: [ :each | flag ifTrue: [ each ] ].
			  aBlock value: [ number ].
			  1 to: 2 do: [ :each | flag ifFalse: [ misses := misses + 1 ] ].
			  done signal ] fork.
		  number := 0.
		  1 to: 2 do: [ :each |  ].
		  flag := true.
		  done wait.
		  misses ~= 1 ]
]

{ #category : 'tests' }
InterleavingExplorerTest >> testAllSchedulesWhenRight [
	| report |
	report := InterleavingExplorer new check: self depositSafely.
	self assert: report failure isNil.
	self assert: report isComplete.
	self assert: report coverage equals: 'all schedules'
]

{ #category : 'tests' }
InterleavingExplorerTest >> testCountsAtomicSteps [
	"Nothing can come between the read and the write of a variable in the same method"

	self assert: (self countAll: [ | x | x := 0. { [ x := x + 1 ]. [ x := x + 1 ] } inParallel. x = 2 ]) equals: 2
]

{ #category : 'tests' }
InterleavingExplorerTest >> testCountsDifferentSchedules [
	"Two processes that each read and write a variable: they do it one after the other, in two orders, or both read before both write, in two orders"

	self assert: (self countAll: (self deposit: 2)) equals: 4
]

{ #category : 'tests' }
InterleavingExplorerTest >> testDeadlockOfTwoMutexes [
	| report |
	report := InterleavingExplorer new check: [
		          | a b |
		          a := Mutex new.
		          b := Mutex new.
		          { [ a critical: [ b critical: [  ] ] ]. [ b critical: [ a critical: [  ] ] ] } inParallel ].
	self assert: report failure kind equals: #deadlock.
	self assert: report schedule size equals: 1
]

{ #category : 'tests' }
InterleavingExplorerTest >> testDeadlockSaysWhoWaitsForWhom [

	| report |
	report := InterleavingExplorer new check: [
			          | a b |
			          a := Mutex new.
			          b := Mutex new.
			          {
				          [ a critical: [ b critical: [ ] ] ].
				          [ b critical: [ a critical: [ ] ] ] } inParallel ].
	self assert: (report failure text includesSubstring: 'process 1 waits for a mutex that process 2 holds').
	self assert: (report failure text includesSubstring: 'process 2 waits for a mutex that process 1 holds')
]

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> testFreshReadBeforeYieldEndsTheRereads [
	"The process learns something new, and gives its turn away before its next step"

	self assert: (self rereadingThen: [ :number | number value = 0 ifTrue: [ Processor yield ] ]) failsAfterSwitches: 3
]

{ #category : 'tests' }
InterleavingExplorerTest >> testLimitNamesThePlace [
	self should: [ InterleavingExplorer new check: [ FileSystem workingDirectory entries size ] ] raise: InterleavingLimit
]

{ #category : 'tests' }
InterleavingExplorerTest >> testLimitOfSwitches [
	| report |
	report := InterleavingExplorer new
		          maxSwitches: 1;
		          randomSchedules: 10;
		          check: self depositSafely.
	self assert: report failure isNil.
	self deny: report isComplete.
	self assert: report coverage equals: 'all schedules with at most 1 switch and 10 random schedules with seed 1'
]

{ #category : 'tests' }
InterleavingExplorerTest >> testLostUpdate [
	| report |
	report := InterleavingExplorer new check: (self deposit: 2).
	self assert: report hasFailed.
	self assert: report failure kind equals: #assertion.
	self assert: report schedule size equals: 1
]

{ #category : 'tests' }
InterleavingExplorerTest >> testNameMadeByTheTest [
	"The run makes the name of the process, and the report still has it when the run is over"

	| report |
	report := InterleavingExplorer new check: [
			          | lock |
			          lock := Semaphore new.
			          [ lock wait ] forkNamed: 'worker ' , 7 printString.
			          Processor yield.
			          true ].
	self assert: report failure kind equals: #leftBehind.
	self assert: (report failure text includesSubstring: 'worker 7').
	self assert: (report story printString includesSubstring: 'worker 7')
]

{ #category : 'tests' }
InterleavingExplorerTest >> testNothingToSwitch [
	| report |
	report := InterleavingExplorer new check: [ 3 + 4 = 7 ].
	self assert: report schedules equals: 1.
	self assert: report isComplete
]

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> testProcessOfHigherPriorityIsNotLost [
	"The active process lowers its own priority, so another one is more important when it is interrupted. That one is then interrupted too, with nobody else of its priority, and goes on itself"

	| report |
	report := InterleavingExplorer new
		          maxSwitches: 2;
		          randomSchedules: 0;
		          check: [
				          | priority turn done |
				          priority := Process slotNamed: #priority.
				          turn := Semaphore new.
				          done := Semaphore new.
				          [
					          4 timesRepeat: [ [ turn wait ] value ].
					          done signal ] forkAt: Processor activePriority + 10.
				          2 timesRepeat: [ [ done signal ] fork ].
				          priority write: Processor activePriority + 10 to: Processor activeProcess.
				          4 timesRepeat: [ turn signal ].
				          priority write: Processor activePriority - 10 to: Processor activeProcess.
				          done signal.
				          4 timesRepeat: [ done wait ].
				          true ].
	self assert: report failure printString equals: 'nil'
]

{ #category : 'tests' }
InterleavingExplorerTest >> testProcessResumedByTwoOthers [
	"The virtual machine puts it into a list twice, and the list can go round. The check has to end nevertheless"

	| report |
	report := InterleavingExplorer new
		          maxSteps: 20000;
		          timeLimit: 2 seconds;
		          check: [
				          | process |
				          process := [ ] newProcess.
				          {
					          [ process resume ].
					          [ process resume ] } inParallel ].
	self assert: report hasFailed
]

{ #category : 'tests' }
InterleavingExplorerTest >> testProcessTerminatedByTwoOthers [
	"Its contexts can then go round in a circle, also when the report tells where each process stands"

	| report |
	report := InterleavingExplorer new
		          maxSteps: 20000;
		          timeLimit: 2 seconds;
		          check: [
				          | process |
				          process := [ Semaphore new wait ] fork.
				          Processor yield.
				          {
					          [ process terminate ].
					          [ process terminate ] } inParallel ].
	self assert: (report failure text includesSubstring: 'computation has been terminated').
	self assert: report replay text equals: report failure text
]

{ #category : 'tests' }
InterleavingExplorerTest >> testRaceIsFoundWithoutAnySwitch [
	"The two processes run one after the other, but nothing says that they must"

	| library run |
	library := ILLibrary new.
	run := ILRun library: library strategy: ILStrategy new.
	run run: (self deposit: 2).
	self assert: run log hasGrown.
	self assert: library sharedLocations size equals: 1
]

{ #category : 'tests' }
InterleavingExplorerTest >> testRandomSchedulesFindABugThatNeedsSwitches [
	| report |
	report := InterleavingExplorer new
		          maxSwitches: 0;
		          randomSchedules: 1000;
		          check: (self deposit: 2).
	self assert: report failure kind equals: #assertion
]

{ #category : 'tests' }
InterleavingExplorerTest >> testReplay [
	| test report |
	test := self deposit: 2.
	report := InterleavingExplorer new check: test.
	10 timesRepeat: [
		| run |
		run := InterleavingExplorer new replay: report schedule of: test.
		self assert: run failure printString equals: report failure printString ]
]

{ #category : 'tests' }
InterleavingExplorerTest >> testReplayOfAnotherTest [
	| report |
	report := InterleavingExplorer new check: (self deposit: 2).
	self should: [ InterleavingExplorer new replay: report schedule of: self depositSafely ] raise: InterleavingMismatch
]

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> testRereadingUpToTheLastTurn [
	"The test fails only when the process is interrupted before the last turn of its loop"

	self
		assert: (self rereading: [ :flag |
					 | misses |
					 misses := 0.
					 1 to: 6 do: [ :each | flag value ifFalse: [ misses := misses + 1 ] ].
					 misses ~= 5 ])
		failsAfterSwitches: 3
]

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> testRereadingWhatIsKnown [
	"The process did nothing else since it got its first turn"

	| test explorer report |
	test := self rereading: [ :flag |
			        1 to: 5 do: [ :each | flag value ].
			        flag value ].
	explorer := InterleavingExplorer new.
	report := explorer check: test.
	self assert: report failure kind equals: #assertion.
	self assert: report schedule size equals: 2.
	self assert: (explorer replay: report schedule of: test) failure printString equals: report failure printString
]

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> testRereadingWithoutEnd [
	"The process waits in a loop, and the search says so"

	| report |
	report := InterleavingExplorer new
		          maxSchedules: 100;
		          randomSchedules: 100;
		          check: (self rereading: [ :flag |
						           [ flag value ] whileFalse.
						           true ]).
	self assert: report failure isNil.
	self deny: report isComplete.
	self assert: (report coverage includesSubstring: 'a process that waits in a loop')
]

{ #category : 'tests' }
InterleavingExplorerTest >> testSameSeedSameSchedules [
	| schedules |
	schedules := (1 to: 2) collect: [ :each |
		             (InterleavingExplorer new
			              maxSwitches: 0;
			              seed: 42;
			              check: (self deposit: 3)) found ].
	self assert: schedules first equals: schedules last
]

{ #category : 'tests' }
InterleavingExplorerTest >> testScheduleCanBeKept [
	| report schedule |
	report := InterleavingExplorer new check: (self deposit: 2).
	schedule := Smalltalk compiler evaluate: report schedule printString.
	self assert: schedule equals: report schedule.
	self assert: (InterleavingExplorer new replay: schedule of: (self deposit: 2)) hasFailed
]

{ #category : 'tests' }
InterleavingExplorerTest >> testShorterSchedule [
	"One switch is enough to lose a deposit, however many processes there are"

	| report |
	report := InterleavingExplorer new
		          maxSwitches: 0;
		          check: (self deposit: 4).
	self assert: report found size > 1.
	self assert: report schedule size equals: 1
]

{ #category : 'tests' }
InterleavingExplorerTest >> testStoryNamesTheLines [

	| report text |
	report := InterleavingExplorer new check: (self deposit: 2).
	text := report printString.
	self assert: (text includesSubstring: 'ILAccountExample>>#deposit:, line 2: self balance').
	self assert: (text includesSubstring: 'reads balance of an ILAccountExample: 0').
	self assert: (text includesSubstring: 'IS INTERRUPTED before ILAccountExample>>#balance:')
]

{ #category : 'tests - telling' }
InterleavingExplorerTest >> testStoryWhereAllWaitForTheTime [
	"No process goes on while the time passes, and the story does not tell how Pharo keeps the time"

	| report |
	report := InterleavingExplorer new check: [
			          | count |
			          count := 0.
			          {
				          [
					          10 milliSeconds wait.
					          count := count + 1 ].
				          [
					          20 milliSeconds wait.
					          count := count + 1 ] } inParallel.
			          count = 1 ].
	self assert: report hasFailed.
	self assert: (report story printString includesSubstring: 'A delay is over').
	self deny: (report story printString includesSubstring: 'of a DelaySemaphoreScheduler')
]

{ #category : 'tests' }
InterleavingExplorerTest >> testStringOfATestIsPutBack [
	"A plugin writes in the string. The next schedule has to find it as it was"

	| string report |
	string := 'Hello' copy.
	report := InterleavingExplorer new check: [
			          | isRight done |
			          isRight := string first = $H.
			          done := Semaphore new.
			          {
				          [ done signal ].
				          [ done wait ] } inParallel.
			          string translateToLowercase.
			          isRight ].
	self assert: report failure isNil.
	self assert: report schedules > 1.
	self assert: string equals: 'Hello'
]

{ #category : 'tests' }
InterleavingExplorerTest >> testTerminationAtEachStep [
	"The money is lost when the process is terminated before it writes"

	| account report |
	report := InterleavingExplorer new
		          checkTermination: [
			          account := ILAccountExample new.
			          account deposit: 1 ]
		          then: [ account isNil or: [ account balance = 1 ] ].
	self assert: report failure kind equals: #assertion.
	self assert: report schedule size equals: 1.
	self assert: report schedule switches first target equals: 'main'
]

{ #category : 'tests' }
InterleavingExplorerTest >> testTerminationLeavesTheMutexFree [
	| account report |
	report := InterleavingExplorer new
		          checkTermination: [
			          account := ILAccountExample new.
			          account depositSafely: 1 ]
		          then: [ account ifNotNil: [ account depositSafely: 1 ] ].
	self assert: report failure isNil.
	self assert: report coverage equals: 'all schedules with at most 1 switch'
]

{ #category : 'tests' }
InterleavingExplorerTest >> testTimeIsAChoice [
	"The delay may be over before the process does what the other one expects"

	| report |
	report := InterleavingExplorer new check: [
		          | done seen |
		          done := false.
		          { [ self class. done := true ]. [ (Delay forSeconds: 5) wait. seen := done ] } inParallel.
		          seen ].
	self assert: report hasFailed.
	self assert: report schedule switches last target equals: 'time'
]

{ #category : 'tests' }
InterleavingExplorerTest >> testWaitingInALoop [
	"The loop has as many turns as one likes, so there is no end of schedules"

	| report |
	report := InterleavingExplorer new
		          maxSchedules: 100;
		          randomSchedules: 100;
		          check: [
				          | flag |
				          flag := false.
				          { [ [ flag ] whileFalse ]. [ flag := true ] } inParallel.
				          flag ].
	self assert: report failure isNil.
	self deny: report isComplete.
	self assert: (report coverage includesSubstring: 'a process that waits in a loop')
]

{ #category : 'tests' }
InterleavingExplorerTest >> testWaitingInALoopThatYields [
	"Each turn of the loop lets the other process make a step, so there is an end"

	| report |
	report := InterleavingExplorer new check: [
		          | flag |
		          flag := false.
		          { [ [ flag ] whileFalse: [ Processor yield ] ]. [ flag := true ] } inParallel.
		          flag ].
	self assert: report failure isNil.
	self assert: report isComplete
]

{ #category : 'tests - exploring' }
InterleavingExplorerTest >> testYieldEndsTheRereads [
	"To give the turn away is more than to read again"

	self assert: (self rereadingThen: [ :number | Processor yield ]) failsAfterSwitches: 3
]
