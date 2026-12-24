"
I am `sync01_bad.c`. A producer waits until there is no item, and the consumer does not take the only one away. This is a deadlock under every schedule. In `sync01_ok.c` there is no item at first, and the consumer takes the one that is produced.
"
Class {
	#name : 'ILOneItemProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'num',
		'mutex',
		'empty',
		'full'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILOneItemProgram class >> ownBenchmarks [

	^ { (self benchmark: 'sync01_bad' corrected: 'sync01_ok') }
]

{ #category : 'threads' }
ILOneItemProgram >> consume: aCount [

	mutex lock.
	[ self num = 0 ] whileTrue: [ full waitWith: mutex ].
	aCount > 0 ifTrue: [ self num: self num - aCount ].
	mutex unlock.
	empty signal
]

{ #category : 'initialization' }
ILOneItemProgram >> initialize [

	super initialize.
	mutex := ILLock new.
	empty := ILCondition new.
	full := ILCondition new
]

{ #category : 'accessing' }
ILOneItemProgram >> num [

	^ num
]

{ #category : 'accessing' }
ILOneItemProgram >> num: anInteger [

	num := anInteger
]

{ #category : 'threads' }
ILOneItemProgram >> produce [

	mutex lock.
	[ self num > 0 ] whileTrue: [ empty waitWith: mutex ].
	self num: self num + 1.
	mutex unlock.
	full signal
]

{ #category : 'running' }
ILOneItemProgram >> run [

	self runWith: 1 taking: 0
]

{ #category : 'running' }
ILOneItemProgram >> runCorrected [

	self runWith: 0 taking: 1
]

{ #category : 'running' }
ILOneItemProgram >> runWith: aCount taking: anotherCount [

	num := aCount.
	{
		[ self produce ].
		[ self consume: anotherCount ] } inParallel
]
