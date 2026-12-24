"
I check how many different schedules and how many end states the library finds for small programs. The numbers come from `benchmarks/count_schedules.py`, which computes them in another language and shares no code with the library:

```
python3 benchmarks/count_schedules.py
```

A difference means that the library misses a schedule, or that it makes one that Pharo cannot make.
"
Class {
	#name : 'ILCountTest',
	#superclass : 'TestCase',
	#category : 'Interleavings-Benchmarks-Tests',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Tests'
}

{ #category : 'asserting' }
ILCountTest >> assert: aBlock schedules: anInteger endStates: anotherInteger [
	"aBlock answers its end state. A limit in time would make the result depend on the machine"

	| report |
	report := InterleavingExplorer new
		          goOnAfterFailures;
		          timeLimit: self defaultTimeLimit;
		          maxSchedules: 100000;
		          check: aBlock.
	self assert: report isComplete.
	self assert: report differentSchedules equals: anInteger.
	self assert: report outcomes asSet size equals: anotherInteger
]

{ #category : 'asserting' }
ILCountTest >> assertBugIn: aString schedules: anInteger endStates: anotherInteger [

	self
		assertProgram: aString
		running: #run
		schedules: anInteger
		endStates: anotherInteger
]

{ #category : 'asserting' }
ILCountTest >> assertCorrected: aString schedules: anInteger [
	"A right program has one end state, whatever the schedule"

	self
		assertProgram: aString
		running: #runCorrected
		schedules: anInteger
		endStates: 1
]

{ #category : 'asserting' }
ILCountTest >> assertProgram: aString running: aSelector schedules: anInteger endStates: anotherInteger [

	| benchmark |
	benchmark := ILProgram benchmarkNamed: aString.
	self
		assert: [
				| program |
				program := benchmark newProgram.
				program noteFailures.
				program perform: aSelector.
				program endState ]
		schedules: anInteger
		endStates: anotherInteger
]

{ #category : 'tests' }
ILCountTest >> count: anInteger turns: anotherInteger [
	"Some processes add 1 to a number, without a lock"

	^ [
		  | program |
		  program := ILMicroProgram new threads: anInteger.
		  (Array new: anInteger withAll: [ anotherInteger timesRepeat: [ program x: program x + 1 ] ]) inParallel.
		  program endState ]
]

{ #category : 'accessing' }
ILCountTest >> defaultTimeLimit [

	^ 5 minutes
]

{ #category : 'tests' }
ILCountTest >> testAccount [

	self assertBugIn: 'account_bad' schedules: 5 endStates: 2.
	self assertCorrected: 'account_bad' schedules: 5
]

{ #category : 'tests' }
ILCountTest >> testBluetooth [

	self assertBugIn: 'bluetooth_driver_bad' schedules: 8 endStates: 5
]

{ #category : 'tests' }
ILCountTest >> testBluetoothCorrected [
	"The driver stops before it began to work, or after"

	self
		assertProgram: 'bluetooth_driver_bad'
		running: #runCorrected
		schedules: 6
		endStates: 2
]

{ #category : 'tests' }
ILCountTest >> testCounter [

	self assert: (self count: 2 turns: 1) schedules: 4 endStates: 2
]

{ #category : 'tests' }
ILCountTest >> testCounterOfThree [
	"36 if a process could be interrupted again as soon as it gets its turn, which never happens"

	self assert: (self count: 3 turns: 1) schedules: 27 endStates: 3
]

{ #category : 'tests' }
ILCountTest >> testCounterTwice [

	self assert: (self count: 2 turns: 2) schedules: 34 endStates: 3
]

{ #category : 'tests' }
ILCountTest >> testDeadlock [

	self assertBugIn: 'deadlock01_bad' schedules: 3 endStates: 2.
	self assertCorrected: 'deadlock01_bad' schedules: 2
]

{ #category : 'tests' }
ILCountTest >> testLazy [

	self assertBugIn: 'lazy01_bad' schedules: 6 endStates: 2.
	self assertCorrected: 'lazy01_bad' schedules: 6
]

{ #category : 'tests' }
ILCountTest >> testReorder [

	self assertBugIn: 'reorder_3_bad' schedules: 17 endStates: 2.
	self assertCorrected: 'reorder_3_bad' schedules: 6
]

{ #category : 'tests' }
ILCountTest >> testStateful [

	self assertCorrected: 'stateful01_ok' schedules: 4
]

{ #category : 'tests' }
ILCountTest >> testTokenRing [

	self assertBugIn: 'token_ring_bad' schedules: 17 endStates: 7
]

{ #category : 'tests' }
ILCountTest >> testTokenRingCorrected [

	self assertCorrected: 'token_ring_bad' schedules: 4
]

{ #category : 'tests' }
ILCountTest >> testTwoStage [

	self assertBugIn: 'twostage_bad' schedules: 3 endStates: 2.
	self assertCorrected: 'twostage_bad' schedules: 2
]
