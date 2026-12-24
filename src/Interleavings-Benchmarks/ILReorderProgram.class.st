"
I am `reorder_3_bad.c`, `reorder_4_bad.c`, `reorder_5_bad.c`, `reorder_10_bad.c` and `reorder_20_bad.c`. Some threads set two variables, others check that either none or both of them are set.

SCTBench has no correct version. Ours uses a mutex.
"
Class {
	#name : 'ILReorderProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'setters',
		'checkers',
		'a',
		'b',
		'mutex'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILReorderProgram class >> ownBenchmarks [

	^ #( #( 3 2 1 ) #( 4 3 1 ) #( 5 4 1 ) #( 10 9 1 ) #( 20 10 10 ) ) collect: [ :each |
		  self benchmark: ('reorder_{1}_bad' format: each) corrected: 'ours' new: [ self new setters: each second checkers: each third ] ]
]

{ #category : 'accessing' }
ILReorderProgram >> a [

	^ a
]

{ #category : 'accessing' }
ILReorderProgram >> a: anInteger [

	a := anInteger
]

{ #category : 'accessing' }
ILReorderProgram >> b [

	^ b
]

{ #category : 'accessing' }
ILReorderProgram >> b: anInteger [

	b := anInteger
]

{ #category : 'threads' }
ILReorderProgram >> check [

	self assert: ((self a = 0 and: [ self b = 0 ]) or: [ self a = 1 and: [ self b = -1 ] ])
]

{ #category : 'running' }
ILReorderProgram >> run [

	self runSetting: [ self set ] checking: [ self check ]
]

{ #category : 'running' }
ILReorderProgram >> runCorrected [

	self
		runSetting: [
				mutex lock.
				self set.
				mutex unlock ]
		checking: [
				mutex lock.
				self check.
				mutex unlock ]
]

{ #category : 'running' }
ILReorderProgram >> runSetting: setBlock checking: checkBlock [

	((Array new: setters withAll: setBlock) , (Array new: checkers withAll: checkBlock)) inParallel
]

{ #category : 'threads' }
ILReorderProgram >> set [

	self a: 1.
	self b: -1
]

{ #category : 'initialization' }
ILReorderProgram >> setters: anInteger checkers: anotherInteger [

	setters := anInteger.
	checkers := anotherInteger.
	a := b := 0.
	mutex := ILLock new
]
