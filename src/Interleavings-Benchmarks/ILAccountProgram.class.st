"
I am `account_bad.c`. One thread pays `y` into an account, one takes `z` from it, and a third compares the balance with a wrong sum when both are done. It fails only if the third comes last. Main does not wait for them. In `account_ok.c` the sum is right.
"
Class {
	#name : 'ILAccountProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'x',
		'y',
		'z',
		'balance',
		'depositDone',
		'withdrawDone',
		'mutex'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILAccountProgram class >> ownBenchmarks [

	^ { (self benchmark: 'account_bad' corrected: 'account_ok') }
]

{ #category : 'accessing' }
ILAccountProgram >> balance [

	^ balance
]

{ #category : 'accessing' }
ILAccountProgram >> balance: anInteger [

	balance := anInteger
]

{ #category : 'threads' }
ILAccountProgram >> check: aSum [

	mutex lock.
	(self depositDone and: [ self withdrawDone ]) ifTrue: [ self assert: self balance = aSum ].
	mutex unlock
]

{ #category : 'threads' }
ILAccountProgram >> deposit [

	mutex lock.
	self balance: self balance + y.
	self depositDone: true.
	mutex unlock
]

{ #category : 'accessing' }
ILAccountProgram >> depositDone [

	^ depositDone
]

{ #category : 'accessing' }
ILAccountProgram >> depositDone: aBoolean [

	depositDone := aBoolean
]

{ #category : 'initialization' }
ILAccountProgram >> initialize [

	super initialize.
	x := 1.
	y := 2.
	z := 4.
	balance := x.
	depositDone := withdrawDone := false.
	mutex := ILLock new
]

{ #category : 'running' }
ILAccountProgram >> run [

	self fork: {
			[ self check: x - y - z ].
			[ self deposit ].
			[ self withdraw ] }
]

{ #category : 'running' }
ILAccountProgram >> runCorrected [

	self fork: {
			[ self check: x + y - z ].
			[ self deposit ].
			[ self withdraw ] }
]

{ #category : 'threads' }
ILAccountProgram >> withdraw [

	mutex lock.
	self balance: self balance - z.
	self withdrawDone: true.
	mutex unlock
]

{ #category : 'accessing' }
ILAccountProgram >> withdrawDone [

	^ withdrawDone
]

{ #category : 'accessing' }
ILAccountProgram >> withdrawDone: aBoolean [

	withdrawDone := aBoolean
]
