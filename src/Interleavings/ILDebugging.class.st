"
I run a test with a schedule that fails, stop just before the step that breaks it, and open the debugger on the process that is about to make it.

Which step this is depends on the failure:
- when an assertion fails, the harm was done before. I stop where the process that was interrupted last gets its turn back, and is about to go on with what it knew before;
- when nothing handles an exception, I stop at the last message that the code under test sends before it is signalled;
- else I stop at the last message that the code under test sends.

A first run finds the step, a second one stops there. The other processes stay where they are, and the debugger shows only this one. What the run wrote is put back when the debugged process ends, for example because the debugger is closed.
"
Class {
	#name : 'ILDebugging',
	#superclass : 'Object',
	#instVars : [
		'explorer',
		'schedule',
		'block',
		'run'
	],
	#category : 'Interleavings-Report',
	#package : 'Interleavings',
	#tag : 'Report'
}

{ #category : 'initialization' }
ILDebugging >> explorer: anExplorer schedule: aSchedule block: aBlock [
	explorer := anExplorer.
	schedule := aSchedule.
	block := aBlock
]

{ #category : 'running' }
ILDebugging >> findPoint: aRun [
	"The last message that the code under test sends before the failure"

	| place |
	aRun failingContext ifNotNil: [ :context | place := aRun machine lastPointWhere: [ :sender | sender == context ] ].
	^ place ifNil: [
		  (aRun machine lastPointWhere: [ :sender | (ILFrame isSystem: sender) not ]) ifNil: [ aRun machine points ] ]
]

{ #category : 'running' }
ILDebugging >> newRun [
	^ explorer newRunWith: (ILReplay switches: schedule switches)
]

{ #category : 'opening' }
ILDebugging >> open [
	"Open the debugger. Put back what the run wrote once the process is over"

	| process |
	process := self stop.
	(ILFrame isCircle: process suspendedContext) ifTrue: [
			self undo.
			InterleavingLimit signal: 'The senders of the process form a circle, and the debugger of Pharo would follow it for ever' ].
	(OupsDebugRequest newForContext: process suspendedContext)
		process: process;
		label: 'Just before the test fails';
		submit.
	[
		[ process isTerminated ] whileFalse: [ (Delay forMilliseconds: 500) wait ].
		self undo ] forkAt: Processor userBackgroundPriority named: 'Interleavings: put back what a debugged test wrote'
]

{ #category : 'running' }
ILDebugging >> stop [
	"Answer the process that is about to make the step that breaks the test"

	| first point |
	first := self newRun.
	first
		watch;
		run: block.
	first hasFailed ifFalse: [ InterleavingMismatch signal: 'The test does not fail with this schedule' ].
	first isFrozen ifTrue: [
		InterleavingLimit signal: 'Pharo would freeze at the next step, because the virtual machine follows a circle for ever' ].
	(first failure kind = #assertion and: [ schedule isEmpty not ]) ifTrue: [
			(self stopWhen: [ :machine | machine stopWhen: schedule switches last process goesOnAfter: schedule size ]) ifNotNil: [
				:process | ^ process ] ].
	point := self findPoint: first.
	^ self stopWhen: [ :machine | machine stopAt: point ]
]

{ #category : 'running' }
ILDebugging >> stopWhen: aCondition [
	run := self newRun.
	^ run stop: block when: aCondition
]

{ #category : 'running' }
ILDebugging >> undo [
	run undo
]
