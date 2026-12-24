Extension { #name : 'TestCase' }

{ #category : '*Interleavings' }
TestCase >> assertInterleavings: aBlock [
	"Run aBlock under many schedules of its processes. Fail with the first one under which it answers false, fails, waits for ever or leaves a process behind"

	^ self assertInterleavings: aBlock startingWith: #(  )
]

{ #category : '*Interleavings' }
TestCase >> assertInterleavings: aBlock startingWith: anArray [
	"The same, but try this schedule first. An InterleavingReport prints it when a test fails"

	^ self interleavingsHoldIn: [ :explorer | explorer check: aBlock startingWith: (InterleavingSchedule fromArray: anArray) ]
]

{ #category : '*Interleavings' }
TestCase >> assertTermination: aBlock then: finalBlock [
	"Terminate the process that runs aBlock at each of its steps, and evaluate finalBlock after each time. It fails as the block of `assertInterleavings:` does"

	^ self interleavingsHoldIn: [ :explorer | explorer checkTermination: aBlock then: finalBlock ]
]

{ #category : '*Interleavings' }
TestCase >> interleavingExplorer [
	"Override me to try more, or less. The time limit keeps a test short enough for CI"

	^ InterleavingExplorer new
		  timeLimit: 5 seconds;
		  yourself
]

{ #category : '*Interleavings' }
TestCase >> interleavingsHoldIn: aBlock [
	"aBlock answers an InterleavingReport for the explorer it gets. The usual limit of SUnit may be shorter than what this takes"

	| explorer report |
	explorer := self interleavingExplorer.
	self timeLimit: explorer longestTime.
	report := aBlock value: explorer.
	(report hasFailed and: [ report failure kind = #skip ]) ifTrue: [ self skip: report failure text ].
	self deny: report hasFailed description: [ report printString ].
	^ report
]

{ #category : '*Interleavings' }
TestCase >> runCaseInterleaved [
	"Run this test, with its setUp and its tearDown, under many schedules of its processes. A test class makes all its tests do so with `runCase ^ self runCaseInterleaved`.
	What a schedule writes is put back after it, so they all begin in the same way"

	self resources do: [ :each | each availableFor: self ].
	self interleavingsHoldIn: [ :explorer |
		(explorer check: [ self runSchedule ]) blockSource: ('[ ({1} selector: {2}) runSchedule ]' format: {
				 self class name.
				 testSelector printString }) ]
]

{ #category : '*Interleavings' }
TestCase >> runSchedule [
	"The test once, as SUnit runs it. Answer true, because the value of a test does not matter. A test that skips itself ends there, and SUnit hears of it when the run is over"

	[
	[
	self setUp.
	self performTest ] ensure: [ self tearDown ] ] on: TestResult skip do: [ :skip | UnhandledError signalForException: skip ].
	^ true
]
