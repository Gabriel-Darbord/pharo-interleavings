"
I am `stack_bad.c`. One thread pushes ten numbers. The other pops as soon as the first number was pushed, and fails when it finds the stack empty. `stack_ok.c` pops only when there is something.
"
Class {
	#name : 'ILStackProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'size',
		'top',
		'elements',
		'flag',
		'mutex'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILStackProgram class >> ownBenchmarks [

	^ { (self benchmark: 'stack_bad' corrected: 'stack_ok') }
]

{ #category : 'accessing' }
ILStackProgram >> flagIsSet [

	^ flag
]

{ #category : 'accessing' }
ILStackProgram >> flagIsSet: aBoolean [

	flag := aBoolean
]

{ #category : 'initialization' }
ILStackProgram >> initialize [

	super initialize.
	size := 10.
	top := 0.
	elements := Array new: size withAll: 0.
	flag := false.
	mutex := ILLock new
]

{ #category : 'stack' }
ILStackProgram >> pop [

	self assert: self top > 0.
	self top: self top - 1.
	^ elements at: self top + 1
]

{ #category : 'threads' }
ILStackProgram >> popAllWhen: aBlock [

	size timesRepeat: [
			mutex lock.
			aBlock value ifTrue: [ self pop ].
			mutex unlock ]
]

{ #category : 'stack' }
ILStackProgram >> push: anInteger [

	self assert: self top < size.
	elements at: self top + 1 put: anInteger.
	self top: self top + 1
]

{ #category : 'threads' }
ILStackProgram >> pushAll [

	1 to: size do: [ :index |
			mutex lock.
			self push: index.
			self flagIsSet: true.
			mutex unlock ]
]

{ #category : 'running' }
ILStackProgram >> run [

	{
		[ self pushAll ].
		[ self popAllWhen: [ self flagIsSet ] ] } inParallel
]

{ #category : 'running' }
ILStackProgram >> runCorrected [

	{
		[ self pushAll ].
		[ self popAllWhen: [ self top > 0 ] ] } inParallel
]

{ #category : 'accessing' }
ILStackProgram >> top [

	^ top
]

{ #category : 'accessing' }
ILStackProgram >> top: anInteger [

	top := anInteger
]
