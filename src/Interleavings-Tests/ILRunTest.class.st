"
I check that a run without any switch does what Pharo does. Most of my tests run a block twice, once in Pharo itself and once in a run, and compare the answers.
"
Class {
	#name : 'ILRunTest',
	#superclass : 'TestCase',
	#category : 'Interleavings-Tests-Machine',
	#package : 'Interleavings-Tests',
	#tag : 'Machine'
}

{ #category : 'helpers' }
ILRunTest >> assertAsInPharo: aBlock [
	"The answer has to be a number, a boolean, a symbol or nil: the run puts back what it wrote in anything else"

	| run |
	run := self runOf: aBlock.
	self assert: run failure printString equals: 'nil'.
	self assert: run result equals: aBlock value
]

{ #category : 'helpers' }
ILRunTest >> runOf: aBlock [
	| run |
	run := ILRun library: ILLibrary new strategy: ILStrategy new.
	run run: aBlock.
	^ run
]

{ #category : 'tests' }
ILRunTest >> testActiveProcessHasNoContext [
	"The virtual machine keeps the context of a process only while another one runs"

	self
		assertAsInPharo: [ Processor activeProcess suspendedContext isNil ];
		assertAsInPharo: [
				[ Processor activeProcess resume ]
					on: PrimitiveFailed
					do: [ :error | error selector ] ]
]

{ #category : 'tests' }
ILRunTest >> testAnswersThatAreMissing [
	"Pharo can take values from the stack of a process it terminates. The process then goes on without some of its variables"

	#( 1 2 3 ) do: [ :count |
			| run |
			run := self runOf: [
					       | semaphore process isOver |
					       isOver := false.
					       semaphore := Semaphore new.
					       process := [
						                  | x y |
						                  x := y := 3.
						                  semaphore wait.
						                  {
							                  x.
							                  y } printString.
						                  isOver := true ] fork.
					       Processor yield.
					       count timesRepeat: [ process suspendedContext pop ].
					       semaphore signal.
					       Processor yield.
					       isOver ].
			self assert: run failure isNil.
			self assert: run result ]
]

{ #category : 'tests' }
ILRunTest >> testArithmetic [

	self
		assertAsInPharo: [ 3 + 4 ];
		assertAsInPharo: [ SmallInteger maxVal + 1 > SmallInteger maxVal ];
		assertAsInPharo: [ 100 factorial \\ 1000000007 ];
		assertAsInPharo: [ (2.5 raisedTo: 7) + 4.5e10 sqrt ];
		assertAsInPharo: [ 10 // 3 + (10 \\ 3) + (7 bitShift: 3) - (1 / 2) * 2 ]
]

{ #category : 'tests - failures' }
ILRunTest >> testAssertionIsAFailure [
	self assert: (self runOf: [ self assert: 3 equals: 4 ]) failure kind equals: #assertion
]

{ #category : 'tests - failures' }
ILRunTest >> testCircleOfContexts [
	"The return looks for the method the block was written in, and goes round for ever"

	| failure |
	failure := (self runOf: [
			            [ :each |
				            [
					            thisContext sender privSender: thisContext.
					            ^ 3 ] value ] value: 1 ]) failure.
	self assert: failure kind equals: #endless.
	self assert: (failure text includesSubstring: 'Pharo would freeze')
]

{ #category : 'tests - failures' }
ILRunTest >> testCircleOfProcesses [
	"The second process is not in the list, which goes round for ever while the virtual machine looks for it"

	| failure |
	failure := (self runOf: [
			            | first second third |
			            first := [ ] newProcess.
			            second := [ ] newProcess.
			            third := [ ] newProcess.
			            first resume.
			            second resume.
			            first resume.
			            Processor yield.
			            third resume.
			            third resume.
			            second suspend ]) failure.
	self assert: failure kind equals: #endless.
	self assert: (failure text includesSubstring: 'Pharo would freeze')
]

{ #category : 'tests' }
ILRunTest >> testClockStartsAtTheSameTime [
	self assert: (self runOf: [ DateAndTime now asUTC year ]) result equals: 2000
]

{ #category : 'tests' }
ILRunTest >> testCollections [

	self
		assertAsInPharo: [ ((1 to: 10) inject: 0 into: [ :a :b | a + b ]) + (#( 3 1 2 ) sorted at: 2) ];
		assertAsInPharo: [ (Set withAll: 'hello world') size ];
		assertAsInPharo: [ ('one two three' substrings collect: [ :each | each reversed ]) last = 'eerht' ];
		assertAsInPharo: [
				| dictionary |
				dictionary := Dictionary new.
				#( a b a ) do: [ :each | dictionary at: each update: [ :count | count + 1 ] initial: 1 ].
				dictionary at: #a ]
]

{ #category : 'tests' }
ILRunTest >> testCompiling [

	self assertAsInPharo: [ (OCParser parseExpression: '3 + 4 foo: 5') allChildren size ]
]

{ #category : 'tests - failures' }
ILRunTest >> testDeadlock [
	| failure |
	failure := (self runOf: [
		            | mutex |
		            mutex := Mutex new.
		            [ mutex critical: [ Semaphore new wait ] ] fork.
		            Processor yield.
		            mutex critical: [ 3 ] ]) failure.
	self assert: failure kind equals: #deadlock.
	self assert: (failure text includesSubstring: 'main waits for a mutex that process 1 holds').
	self assert: (failure text includesSubstring: 'process 1 waits for a Semaphore')
]

{ #category : 'tests' }
ILRunTest >> testDelayMovesTheClock [
	| run |
	run := self runOf: [ | start | start := Time microsecondClockValue. (Delay forSeconds: 3000) wait. Time microsecondClockValue - start ].
	self assert: run result equals: 3000 * 1000000
]

{ #category : 'tests - failures' }
ILRunTest >> testEndlessLoop [
	self assert: (self runOf: [ [ true ] whileTrue ]) failure kind equals: #endless
]

{ #category : 'tests' }
ILRunTest >> testEnsure [
	self assertAsInPharo: [
		| x |
		x := 1.
		[ [ x := x * 10. 1 / 0 ] ensure: [ x := x + 1 ] ] on: ZeroDivide do: [ :error | x := x * 2 ].
		x ]
]

{ #category : 'tests - failures' }
ILRunTest >> testErrorInAnotherProcessIsAFailure [
	| failure |
	failure := (self runOf: [ [ 1 / 0 ] fork. Processor yield ]) failure.
	self assert: failure kind equals: #error.
	self assert: failure processName equals: 'process 1'
]

{ #category : 'tests - failures' }
ILRunTest >> testErrorIsAFailure [
	| failure |
	failure := (self runOf: [ 1 / 0 ]) failure.
	self assert: failure kind equals: #error.
	self assert: (failure text includesSubstring: 'ZeroDivide')
]

{ #category : 'tests' }
ILRunTest >> testExceptionFromAnotherProcess [
	self assertAsInPharo: [
		| process x |
		process := [ [ Semaphore new wait ] on: Error do: [ :error | x := error messageText size ] ] fork.
		Processor yield.
		process signalException: (Error new messageText: 'four').
		Processor yield.
		x ]
]

{ #category : 'tests' }
ILRunTest >> testExceptions [
	self
		assertAsInPharo: [ [ 1 / 0 ] on: ZeroDivide do: [ :error | error return: 5 ] ];
		assertAsInPharo: [ [ Warning signal. 5 ] on: Warning do: [ :warning | warning resume: 3 ] ];
		assertAsInPharo: [ [ [ 1 / 0 ] on: ZeroDivide do: [ :error | error pass ] ] on: Error do: [ :error | error return: 8 ] ];
		assertAsInPharo: [ [ [ Warning signal ] on: Warning do: [ :warning | warning outer + 1 ] ] on: Warning do: [ :warning | warning resume: 8 ] ];
		assertAsInPharo: [ | count | count := 0. [ count := count + 1. count < 3 ifTrue: [ Error signal ]. count ] on: Error do: [ :error | error retry ] ];
		assertAsInPharo: [ [ nil foo ] on: MessageNotUnderstood do: [ :error | error message selector ] ]
]

{ #category : 'tests - failures' }
ILRunTest >> testFalseIsAFailure [
	self assert: (self runOf: [ 3 = 4 ]) failure kind equals: #assertion
]

{ #category : 'tests' }
ILRunTest >> testFlagsArePutBack [

	| object |
	object := 'Hello' copy.
	self assert: (self runOf: [
				 object beReadOnlyObject.
				 object pinInMemory.
				 object isReadOnlyObject and: [ object isPinnedInMemory ] ]) result.
	self deny: object isReadOnlyObject.
	self deny: object isPinnedInMemory
]

{ #category : 'tests' }
ILRunTest >> testFork [
	self assertAsInPharo: [
		| x done |
		x := 1.
		done := Semaphore new.
		[ x := x * 3. done signal ] fork.
		[ x := x + 4. done signal ] fork.
		done wait; wait.
		x ]
]

{ #category : 'tests' }
ILRunTest >> testIdentifiers [
	"They are the same in each run, and different in one run"

	| first |
	first := (self runOf: [ UUID new hash ]) result.
	self assert: (self runOf: [ UUID new hash ]) result equals: first.
	self assert: (self runOf: [
				 | one |
				 one := UUID new.
				 (UUID fromString: one asString) = one and: [ UUID new ~= one ] ]) result
]

{ #category : 'tests' }
ILRunTest >> testIdentityHashesAreTheSameInEachRun [
	"Also the hash of an object that the library itself has to look up"

	{
		[ Object new identityHash ].
		[
			| object |
			object := OrderedCollection new.
			object add: 3.
			object identityHash ].
		[ Object new copy identityHash + { 1 } identityHash + Semaphore new identityHash ] } do: [ :each |
		self assert: (self runOf: each) result equals: (self runOf: each) result ]
]

{ #category : 'tests - failures' }
ILRunTest >> testLimits [
	"Each message names the method that leaves what the library controls"

	{
		([ FileLocator temp exists ] -> 'FileAttributesPlugin').
		([ (ExternalAddress new fromInteger: 4096) integerAt: 1 size: 4 signed: true ] -> 'primitiveFFIIntegerAt').
		([ (Form extent: 1 @ 1) fillBlack ] -> 'BitBlt').
		([ Smalltalk vm parameterAt: 25 put: 1 ] -> 'parameterAt:put:').
		([ [ thisContext privSender: thisContext ] value ] -> '] in ILRunTest>>#testLimits returns to a method that is over') } do: [
			:each |
			self
				should: [ self runOf: each key ]
				raise: InterleavingLimit
				whoseDescriptionIncludes: each value
				description: each value ]
]

{ #category : 'tests' }
ILRunTest >> testMonitor [
	self assertAsInPharo: [
		| monitor x |
		monitor := Monitor new.
		x := 0.
		[ monitor critical: [ x := 5. monitor signal ] ] fork.
		monitor critical: [ monitor waitUntil: [ x = 5 ]. x ] ]
]

{ #category : 'tests' }
ILRunTest >> testMutex [
	self assertAsInPharo: [
		| x mutex done |
		x := 1.
		mutex := Mutex new.
		done := Semaphore new.
		[ mutex critical: [ x := x + 1. Processor yield. x := x * 4 ]. done signal ] fork.
		[ mutex critical: [ mutex critical: [ x := x + 10 ] ]. done signal ] fork.
		done wait; wait.
		x ]
]

{ #category : 'tests' }
ILRunTest >> testNumbersInByteArraysArePutBack [

	| bytes doubles |
	bytes := ByteArray new: 24.
	doubles := Float64Array with: 1.0 with: 2.0.
	self
		assert: (self runOf: [
					 bytes int32AtOffset: 4 put: -5.
					 bytes float64AtOffset: 8 put: 0.5.
					 bytes pointerAtOffset: 16 put: (ExternalAddress new fromInteger: 4096).
					 doubles at64Bits: 8 put: 7.0.
					 {
						 (bytes int32AtOffset: 4).
						 (bytes float64AtOffset: 8).
						 (bytes pointerAtOffset: 16) asInteger.
						 (doubles at: 2) } ]) result
		equals: { -5. 0.5. 4096. 7.0 }.
	self assert: bytes equals: (ByteArray new: 24).
	self assert: doubles asArray equals: #( 1.0 2.0 )
]

{ #category : 'tests' }
ILRunTest >> testObjectsArePutBack [
	| collection x |
	collection := OrderedCollection with: 1.
	x := 3.
	self assert: (self runOf: [ collection add: 5; removeFirst. x := 8. collection first + x ]) result equals: 13.
	self assert: collection asArray equals: #( 1 ).
	self assert: x equals: 3
]

{ #category : 'tests' }
ILRunTest >> testOthersSeeNothingOfARun [
	"What a run writes is put back before another process of the image can see it"

	| shared seen watcher |
	shared := OrderedCollection new.
	seen := Set new.
	watcher := [
		           [
			           seen add: shared size.
			           1 milliSecond wait ] repeat ] forkAt: Processor userInterruptPriority.
	[ 3 timesRepeat: [ self runOf: [ 1 to: 5000 do: [ :index | shared add: index ] ] ] ] ensure: [ watcher terminate ].
	self assertCollection: seen hasSameElements: #( 0 )
]

{ #category : 'tests - failures' }
ILRunTest >> testOutsideProcessIsALimit [
	| process |
	process := [  ] newProcess.
	self should: [ self runOf: [ process resume ] ] raise: InterleavingLimit
]

{ #category : 'tests' }
ILRunTest >> testPerform [
	self
		assertAsInPharo: [ 3 perform: #+ with: 4 ];
		assertAsInPharo: [ 3 perform: #between:and: withArguments: #( 1 5 ) ];
		assertAsInPharo: [ #( 1 2 ) perform: #size withArguments: #(  ) inSuperclass: Object ];
		assertAsInPharo: [ [ :a :b :c :d | a + b + c + d ] valueWithArguments: #( 1 2 3 4 ) ]
]

{ #category : 'tests' }
ILRunTest >> testPriorities [
	self assertAsInPharo: [
		| x done |
		x := 1.
		done := Semaphore new.
		[ x := x * 7. done signal ] forkAt: Processor activePriority - 1.
		[ x := x + 2 ] forkAt: Processor activePriority + 1.
		x := x * 5.
		done wait.
		x ]
]

{ #category : 'tests - failures' }
ILRunTest >> testProcessLeftBehind [
	| failure run |
	failure := (self runOf: [ [ Semaphore new wait ] fork ]) failure.
	self assert: failure kind equals: #leftBehind.
	run := ILRun library: ILLibrary new strategy: ILStrategy new.
	run
		allowsLeftBehind: true;
		run: [ [ Semaphore new wait ] fork ].
	self deny: run hasFailed
]

{ #category : 'tests' }
ILRunTest >> testProcessLocalVariables [

	self assertAsInPharo: [
			| x |
			x := CurrentExecutionEnvironment value isNotNil.
			x ]
]

{ #category : 'tests - failures' }
ILRunTest >> testProcessNeverStartedIsNotLeftBehind [
	self deny: (self runOf: [ [ 3 ] newProcess ]) hasFailed
]

{ #category : 'tests - failures' }
ILRunTest >> testResumedTwice [
	"The virtual machine puts the first process into the list once more, behind the second one, which is lost. In Pharo it would stay so, therefore the test does not compare"

	| run |
	run := self runOf: [
			       | first second x |
			       x := 0.
			       first := [ x := x + 1 ] newProcess.
			       second := [ x := x + 10 ] newProcess.
			       first resume.
			       second resume.
			       first resume.
			       Processor yield.
			       x ].
	self assert: run result equals: 1.
	self assert: run failure kind equals: #leftBehind.
	self assert: (run failure text includesSubstring: 'process 2 was lost by the virtual machine')
]

{ #category : 'tests' }
ILRunTest >> testReturnFromBlock [
	self assertAsInPharo: [ (#( 1 2 3 ) detect: [ :each | each > 1 ]) + (#( 1 2 3 ) indexOf: 3) ]
]

{ #category : 'tests' }
ILRunTest >> testSharedQueue [
	self assertAsInPharo: [
		| queue |
		queue := SharedQueue new.
		[ 1 to: 5 do: [ :each | queue nextPut: each ] ] fork.
		(1 to: 5) inject: 0 into: [ :sum :each | sum * 2 + queue next ] ]
]

{ #category : 'tests' }
ILRunTest >> testStringsArePutBack [
	"A plugin of the virtual machine writes in them"

	| string text |
	string := 'Hello' copy.
	text := Array with: 'World' copy.
	self assert: (self runOf: [
				 string translateToLowercase.
				 text first translateToLowercase.
				 string = 'hello' and: [ text first = 'world' ] ]) result.
	self assert: string equals: 'Hello'.
	self assert: text equals: #( 'World' )
]

{ #category : 'tests' }
ILRunTest >> testSuspendAndResume [
	self assertAsInPharo: [
		| process x |
		x := 0.
		process := [ [ x := x + 1. Processor yield ] repeat ] fork.
		5 timesRepeat: [ Processor yield ].
		process suspend.
		Processor yield.
		process resume.
		Processor yield.
		process terminate.
		x ]
]

{ #category : 'tests' }
ILRunTest >> testTerminate [
	self
		assertAsInPharo: [ | process | process := [ Semaphore new wait ] fork. Processor yield. process terminate. process isTerminated ];
		assertAsInPharo: [ | process x | process := [ [ Semaphore new wait ] ensure: [ x := 3 ] ] fork. Processor yield. process terminate. x ];
		assertAsInPharo: [ | process | process := [ 3 ] fork. process terminate. process isTerminated ];
		assertAsInPharo: [ | x | x := 1. [ [ Processor activeProcess terminate ] ensure: [ x := 2 ] ] fork. Processor yield. x ];
		assertAsInPharo: [ | process mutex | mutex := Mutex new. process := [ mutex critical: [ Semaphore new wait ] ] fork. Processor yield. process terminate. mutex critical: [ 4 ] ]
]

{ #category : 'tests' }
ILRunTest >> testTerminateInCriticalOfEnsureBlock [
	"Pharo ends the ensure: block of a process that waits for a semaphore. It then goes on after critical:, which has no answer"

	self assertAsInPharo: [
			| semaphore trace process |
			semaphore := Semaphore new.
			trace := 0.
			process := [
				           [ ] ensure: [
						           semaphore critical: [ trace := trace + 1 ].
						           trace := trace + 10 ] ] forkAt: Processor activePriority + 1.
			process terminate.
			semaphore signal.
			trace ]
]

{ #category : 'tests' }
ILRunTest >> testTimeouts [
	self
		assertAsInPharo: [ Semaphore new waitTimeoutMilliseconds: 5 ];
		assertAsInPharo: [ [ (Delay forSeconds: 3) wait ] valueWithin: 5 milliSeconds onTimeout: [ 7 ] ];
		assertAsInPharo: [ [ 6 ] valueWithin: 3 seconds onTimeout: [ 7 ] ].
	self deny: (self runOf: [ | done | done := Semaphore new. [ (Delay forMilliseconds: 20) wait. done signal ] fork. done waitTimeoutMilliseconds: 50 ]) result
]

{ #category : 'tests' }
ILRunTest >> testYield [
	self assertAsInPharo: [
		| x done |
		x := 1.
		done := Semaphore new.
		[ x := x * 3. Processor yield. x := x * 5. done signal ] fork.
		[ x := x + 4. Processor yield. x := x + 6. done signal ] fork.
		done wait; wait.
		x ]
]
