"
I am `twostage_bad.c` and `twostage_100_bad.c`. Some threads write two values, each under a lock of its own. Others read them, and can come between the two.

SCTBench has no correct version. Ours holds both locks for the whole work.
"
Class {
	#name : 'ILTwoStageProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'writers',
		'readers',
		'data1',
		'data2',
		'lock1',
		'lock2'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILTwoStageProgram class >> ownBenchmarks [

	^ {
		  (self benchmark: 'twostage_bad' corrected: 'ours' new: [ self new writers: 1 readers: 1 ]).
		  (self benchmark: 'twostage_100_bad' corrected: 'ours' new: [ self new writers: 99 readers: 1 ]) }
]

{ #category : 'accessing' }
ILTwoStageProgram >> data1 [

	^ data1
]

{ #category : 'accessing' }
ILTwoStageProgram >> data1: anInteger [

	data1 := anInteger
]

{ #category : 'accessing' }
ILTwoStageProgram >> data2 [

	^ data2
]

{ #category : 'accessing' }
ILTwoStageProgram >> data2: anInteger [

	data2 := anInteger
]

{ #category : 'threads' }
ILTwoStageProgram >> read [

	| seen1 seen2 |
	lock1 lock.
	self data1 = 0 ifTrue: [ ^ lock1 unlock ].
	seen1 := self data1.
	lock1 unlock.
	lock2 lock.
	seen2 := self data2.
	lock2 unlock.
	self assert: seen2 = (seen1 + 1)
]

{ #category : 'threads' }
ILTwoStageProgram >> readSafely [

	| seen1 seen2 |
	lock1 lock.
	lock2 lock.
	seen1 := self data1.
	seen2 := self data2.
	lock2 unlock.
	lock1 unlock.
	seen1 = 0 ifFalse: [ self assert: seen2 = (seen1 + 1) ]
]

{ #category : 'running' }
ILTwoStageProgram >> run [

	self runWriting: [ self write ] reading: [ self read ]
]

{ #category : 'running' }
ILTwoStageProgram >> runCorrected [

	self runWriting: [ self writeSafely ] reading: [ self readSafely ]
]

{ #category : 'running' }
ILTwoStageProgram >> runWriting: writeBlock reading: readBlock [

	((Array new: writers withAll: writeBlock) , (Array new: readers withAll: readBlock)) inParallel
]

{ #category : 'threads' }
ILTwoStageProgram >> write [

	lock1 lock.
	self data1: 1.
	lock1 unlock.
	lock2 lock.
	self data2: self data1 + 1.
	lock2 unlock
]

{ #category : 'threads' }
ILTwoStageProgram >> writeSafely [

	lock1 lock.
	lock2 lock.
	self data1: 1.
	self data2: self data1 + 1.
	lock2 unlock.
	lock1 unlock
]

{ #category : 'initialization' }
ILTwoStageProgram >> writers: anInteger readers: anotherInteger [

	writers := anInteger.
	readers := anotherInteger.
	data1 := data2 := 0.
	lock1 := ILLock new.
	lock2 := ILLock new
]
