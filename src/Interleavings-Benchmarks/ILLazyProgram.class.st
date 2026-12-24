"
I am `lazy01_bad.c`. One thread adds 1 to a number, one adds 2, and the third fails when it finds 3 or more. `lazy01_ok.c` starts the third one first and has no assertion.
"
Class {
	#name : 'ILLazyProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'data',
		'mutex'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILLazyProgram class >> ownBenchmarks [

	^ { (self benchmark: 'lazy01_bad' corrected: 'lazy01_ok') }
]

{ #category : 'threads' }
ILLazyProgram >> add: anInteger [

	mutex lock.
	self data: self data + anInteger.
	mutex unlock
]

{ #category : 'accessing' }
ILLazyProgram >> data [

	^ data
]

{ #category : 'accessing' }
ILLazyProgram >> data: anInteger [

	data := anInteger
]

{ #category : 'initialization' }
ILLazyProgram >> initialize [

	super initialize.
	data := 0.
	mutex := ILLock new
]

{ #category : 'threads' }
ILLazyProgram >> look: aBlock [

	mutex lock.
	self data >= 3 ifTrue: [ aBlock value ].
	mutex unlock
]

{ #category : 'running' }
ILLazyProgram >> run [

	{
		[ self add: 1 ].
		[ self add: 2 ].
		[ self look: [ self assert: false ] ] } inParallel
]

{ #category : 'running' }
ILLazyProgram >> runCorrected [

	{
		[ self look: [ ] ].
		[ self add: 1 ].
		[ self add: 2 ] } inParallel
]
