"
Each of my tests runs under many schedules of the processes it starts, with its `setUp` and its `tearDown`. An existing test class that I become the superclass of needs no other change:

```smalltalk
InterleavingTestCase << #AccountTest
	slots: { #account };
	package: 'Bank-Tests'.

AccountTest >> setUp
	super setUp.
	account := Account new

AccountTest >> testDeposit
	{ [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
	self assert: account balance equals: 2
```

A test fails when an assertion fails, when nothing handles an exception in one of its processes, when it waits for ever, or when it leaves a process behind. The failure tells the schedule.

Override `interleavingExplorer` to try more schedules, or fewer. A test class that has another superclass gets the same with one method, `runCase ^ self runCaseInterleaved`, or uses `assertInterleavings:` in some of its tests.
"
Class {
	#name : 'InterleavingTestCase',
	#superclass : 'TestCase',
	#category : 'Interleavings-Core',
	#package : 'Interleavings',
	#tag : 'Core'
}

{ #category : 'testing' }
InterleavingTestCase class >> isAbstract [
	^ self == InterleavingTestCase
]

{ #category : 'running' }
InterleavingTestCase >> runCase [
	self runCaseInterleaved
]
