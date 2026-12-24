"
I follow one real process of an `ILNativeRun`. I count how often it comes by each gate, and hold it up when the plan says so.
"
Class {
	#name : 'ILTrack',
	#superclass : 'Object',
	#instVars : [
		'label',
		'process',
		'counts',
		'passages',
		'next',
		'children',
		'isHeldUp'
	],
	#category : 'Interleavings-Confirmation',
	#package : 'Interleavings',
	#tag : 'Confirmation'
}

{ #category : 'instance creation' }
ILTrack class >> label: aString process: aProcess passages: aCollection gates: anInteger [
	^ self new
		  label: aString process: aProcess passages: aCollection gates: anInteger;
		  yourself
]

{ #category : 'running' }
ILTrack >> comeBy: aNumber in: aNativeRun [
	"Nothing here may be code that a gate could be in, before I know that my process is held up. What it runs then is not part of the test. A deadline can end it with an exception"

	| count passage |
	isHeldUp ifTrue: [ ^ self ].
	count := (counts at: aNumber) + 1.
	counts at: aNumber put: count.
	next > passages size ifTrue: [ ^ self ].
	passage := passages at: next.
	(passage isAt: aNumber count: count) ifFalse: [ ^ self ].
	next := next + 1.
	isHeldUp := true.
	[ passage holdUpIn: aNativeRun ] ensure: [ isHeldUp := false ]
]

{ #category : 'testing' }
ILTrack >> hasEnded [
	^ process isTerminated
]

{ #category : 'testing' }
ILTrack >> hasMovedFrom: anArray [
	"Whether my process does not wait any more where it did. It may wait somewhere else already"

	^ self isWaiting not or: [ (process instVarAt: 2) ~~ anArray first or: [ (process instVarAt: 4) ~~ anArray last ] ]
]

{ #category : 'testing' }
ILTrack >> isLeft [
	"Whether my process has begun and not ended. This is asked when nothing goes on any more"

	| context |
	self hasEnded ifTrue: [ ^ false ].
	context := process instVarAt: 2.
	^ context sender isNotNil or: [ context pc ~= context startpc ]
]

{ #category : 'testing' }
ILTrack >> isWaiting [
	"Whether my process waits for a semaphore, or is suspended and in no list"

	| list |
	list := process instVarAt: 4.
	^ list isNil or: [ list class == Semaphore ]
]

{ #category : 'accessing' }
ILTrack >> label [
	^ label
]

{ #category : 'initialization' }
ILTrack >> label: aString process: aProcess passages: aCollection gates: anInteger [

	label := aString.
	process := aProcess.
	passages := aCollection asArray.
	counts := Array new: anInteger withAll: 0.
	next := 1.
	children := 0.
	isHeldUp := false
]

{ #category : 'order of the processes' }
ILTrack >> moveTo: aProcessList [
	"My process is ready, but Pharo does not know this list, so it does not go on. A process that terminates it, or signals an exception in it, puts it back into the line of Pharo as usual"

	process suspend.
	aProcessList add: process.
	process instVarAt: 4 put: aProcessList
]

{ #category : 'accessing' }
ILTrack >> newChildLabel [
	children := children + 1.
	^ ILProcess label: children of: label
]

{ #category : 'accessing' }
ILTrack >> process [
	^ process
]

{ #category : 'accessing' }
ILTrack >> stand [
	"The context where my process waits, and the semaphore"

	^ {
		  (process instVarAt: 2).
		  (process instVarAt: 4) }
]
