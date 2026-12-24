"
I am the same queue, and I note in an `ILCallTrace` which of my operations each thread is in, and how far.
"
Class {
	#name : 'ILTracedQueue',
	#superclass : 'ILSpinningQueue',
	#instVars : [
		'trace'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'locking' }
ILTracedQueue >> acquire [

	trace
		advance;
		enter: #acquire.
	super acquire.
	trace leave
]

{ #category : 'initialization' }
ILTracedQueue >> forgetFreePlace [
	"The bug is not in the queue here"

	
]

{ #category : 'accessing' }
ILTracedQueue >> head [

	trace advance.
	^ super head
]

{ #category : 'accessing' }
ILTracedQueue >> head: anInteger [

	trace advance.
	super head: anInteger
]

{ #category : 'initialization' }
ILTracedQueue >> initialize [

	super initialize.
	trace := ILCallTrace new
]

{ #category : 'initialization' }
ILTracedQueue >> makeRoom [

	trace makeRoom
]

{ #category : 'operations' }
ILTracedQueue >> pop [

	| task |
	trace enter: #pop.
	task := super pop.
	trace leave.
	^ task
]

{ #category : 'operations' }
ILTracedQueue >> popAlone [

	| task |
	trace
		advance;
		enter: #popAlone.
	task := super popAlone.
	trace leave.
	^ task
]

{ #category : 'operations' }
ILTracedQueue >> push: aTask [

	trace enter: #push:.
	super push: aTask.
	trace leave
]

{ #category : 'operations' }
ILTracedQueue >> pushAlone: aTask [

	trace
		advance;
		enter: #pushAlone:.
	super pushAlone: aTask.
	trace leave
]

{ #category : 'locking' }
ILTracedQueue >> release [

	trace
		advance;
		enter: #release.
	super release.
	trace leave
]

{ #category : 'operations' }
ILTracedQueue >> steal [

	| task |
	trace enter: #steal.
	task := super steal.
	trace leave.
	^ task
]

{ #category : 'accessing' }
ILTracedQueue >> tail [

	trace advance.
	^ super tail
]

{ #category : 'accessing' }
ILTracedQueue >> tail: anInteger [

	trace advance.
	super tail: anInteger
]

{ #category : 'initialization' }
ILTracedQueue >> threads: aCollection [

	trace threads: aCollection
]
