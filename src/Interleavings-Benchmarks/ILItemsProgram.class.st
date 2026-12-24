"
I am `sync02_bad.c`. A producer waits until there is no item, then makes one; the consumer takes one. There are two items at first and each thread has two turns, so the producer waits for ever or makes its last item too late, which is a deadlock under every schedule. In `sync02_ok.c` there is no item at first and each thread has twenty turns.
"
Class {
	#name : 'ILItemsProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'n',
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
ILItemsProgram class >> ownBenchmarks [

	^ { (self benchmark: 'sync02_bad' corrected: 'sync02_ok') }
]

{ #category : 'threads' }
ILItemsProgram >> consume [

	n timesRepeat: [
			mutex lock.
			[ self num = 0 ] whileTrue: [ full waitWith: mutex ].
			self num: self num - 1.
			mutex unlock.
			empty signal ]
]

{ #category : 'initialization' }
ILItemsProgram >> initialize [

	super initialize.
	mutex := ILLock new.
	empty := ILCondition new.
	full := ILCondition new
]

{ #category : 'accessing' }
ILItemsProgram >> num [

	^ num
]

{ #category : 'accessing' }
ILItemsProgram >> num: anInteger [

	num := anInteger
]

{ #category : 'threads' }
ILItemsProgram >> produce [

	n timesRepeat: [
			mutex lock.
			[ self num > 0 ] whileTrue: [ empty waitWith: mutex ].
			self num: self num + 1.
			mutex unlock.
			full signal ]
]

{ #category : 'running' }
ILItemsProgram >> run [

	self runWith: 2 turns: 2
]

{ #category : 'running' }
ILItemsProgram >> runCorrected [

	self runWith: 0 turns: 20
]

{ #category : 'running' }
ILItemsProgram >> runWith: aCount turns: anInteger [

	num := aCount.
	n := anInteger.
	{
		[ self produce ].
		[ self consume ] } inParallel
]
