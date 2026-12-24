"
I am `stateful06_ok.c` and `stateful20_ok.c`. One or two threads add 5 to a number again and again. Another adds 0, 1, 2 and so on, and expects that dividing by 5 never leaves 2. Main does not wait for the second one that adds 5.
"
Class {
	#name : 'ILRemainderProgram',
	#superclass : 'ILCorrectProgram',
	#instVars : [
		'turns',
		'adders',
		'data',
		'mutex'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILRemainderProgram class >> ownBenchmarks [

	^ {
		  (self benchmark: 'stateful06_ok' corrected: 'stateful06_ok' new: [ self new turns: 19 adders: 1 ]).
		  (self benchmark: 'stateful20_ok' corrected: 'stateful20_ok' new: [ self new turns: 20 adders: 2 ]) }
]

{ #category : 'threads' }
ILRemainderProgram >> addFives [

	turns timesRepeat: [
			mutex lock.
			self data: self data + 5.
			mutex unlock ]
]

{ #category : 'threads' }
ILRemainderProgram >> addNumbers [

	0 to: turns - 1 do: [ :each |
			mutex lock.
			self data: self data + each.
			self assert: self data \\ 5 ~= 2.
			mutex unlock ]
]

{ #category : 'accessing' }
ILRemainderProgram >> data [

	^ data
]

{ #category : 'accessing' }
ILRemainderProgram >> data: anInteger [

	data := anInteger
]

{ #category : 'running' }
ILRemainderProgram >> run [

	| done |
	done := Semaphore new.
	[
		self addFives.
		done signal ] fork.
	[
		self addNumbers.
		done signal ] fork.
	adders = 2 ifTrue: [ [ self addFives ] fork ].
	done wait.
	done wait
]

{ #category : 'initialization' }
ILRemainderProgram >> turns: anInteger adders: anotherInteger [

	turns := anInteger.
	adders := anotherInteger.
	data := 10.
	mutex := ILLock new
]
