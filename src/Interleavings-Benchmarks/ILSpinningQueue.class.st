"
I am the same queue with a lock that does not wait: a thread that finds it locked gives its turn away and tries again. Pharo does not switch processes between two assignments, so these take the place of the atomic exchange of C.
"
Class {
	#name : 'ILSpinningQueue',
	#superclass : 'ILWorkStealingQueue',
	#instVars : [
		'lock'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'locking' }
ILSpinningQueue >> acquire [

	[ self exchangeLock = 0 ] whileFalse: [ Processor yield ]
]

{ #category : 'locking' }
ILSpinningQueue >> exchangeLock [
	"Lock, and answer 1 when it was locked already"

	| old |
	old := lock.
	lock := 1.
	^ old
]

{ #category : 'initialization' }
ILSpinningQueue >> initialize [

	super initialize.
	lock := 0
]

{ #category : 'locking' }
ILSpinningQueue >> release [

	lock := 0
]
