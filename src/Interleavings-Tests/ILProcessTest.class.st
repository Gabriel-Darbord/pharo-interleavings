"
I check when a process counts as waiting in a loop. `context` is the place where it stands.
"
Class {
	#name : 'ILProcessTest',
	#superclass : 'TestCase',
	#instVars : [
		'process',
		'context'
	],
	#category : 'Interleavings-Tests-Machine',
	#package : 'Interleavings-Tests',
	#tag : 'Machine'
}

{ #category : 'running' }
ILProcessTest >> setUp [

	super setUp.
	process := ILProcess on: Processor activeProcess id: 1 index: 1.
	context := [ ] asContext
]

{ #category : 'tests' }
ILProcessTest >> testFreshReadClearsWhatWasSeen [
	"After it, the process may come to the same place once more before it counts as waiting"

	process rereads: 4.
	self deny: (process isTurningAt: context).
	self assert: (process isTurningAt: context).
	process rereads: 0.
	self deny: (process isTurningAt: context).
	process rereads: 4.
	self deny: (process isTurningAt: context).
	self assert: (process isTurningAt: context)
]

{ #category : 'tests' }
ILProcessTest >> testManyRereadsAreALoop [
	"Also when the process stands at another place each time"

	process rereads: 30.
	self deny: (process isTurningAt: context).
	process rereads: 31.
	self assert: (process isTurningAt: [ ] asContext)
]
