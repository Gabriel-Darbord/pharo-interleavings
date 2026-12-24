"
I am `stateful01_ok.c`. Two threads change two numbers, each time under the same mutex.
"
Class {
	#name : 'ILStatefulProgram',
	#superclass : 'ILCorrectProgram',
	#instVars : [
		'data1',
		'data2',
		'mutex'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILStatefulProgram class >> ownBenchmarks [

	^ { (self benchmark: 'stateful01_ok' corrected: 'stateful01_ok') }
]

{ #category : 'threads' }
ILStatefulProgram >> add: anInteger then: anotherInteger [

	mutex lock.
	self data1: self data1 + anInteger.
	mutex unlock.
	mutex lock.
	self data2: self data2 + anotherInteger.
	mutex unlock
]

{ #category : 'accessing' }
ILStatefulProgram >> data1 [

	^ data1
]

{ #category : 'accessing' }
ILStatefulProgram >> data1: anInteger [

	data1 := anInteger
]

{ #category : 'accessing' }
ILStatefulProgram >> data2 [

	^ data2
]

{ #category : 'accessing' }
ILStatefulProgram >> data2: anInteger [

	data2 := anInteger
]

{ #category : 'initialization' }
ILStatefulProgram >> initialize [

	super initialize.
	data1 := data2 := 10.
	mutex := ILLock new
]

{ #category : 'running' }
ILStatefulProgram >> run [

	{
		[ self add: 1 then: 1 ].
		[ self add: 5 then: -6 ] } inParallel
]
