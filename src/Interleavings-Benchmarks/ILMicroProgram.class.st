"
I am `micro_2_ok.c`, `micro_3_ok.c` and `micro_10_ok.c`. Each thread adds 1 to a number a hundred times without any lock, and then expects it to be positive. Additions get lost, but never all of them.
"
Class {
	#name : 'ILMicroProgram',
	#superclass : 'ILCorrectProgram',
	#instVars : [
		'threads',
		'x'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILMicroProgram class >> ownBenchmarks [

	^ #( 2 3 10 ) collect: [ :each |
		  | name |
		  name := 'micro_{1}_ok' format: { each }.
		  self benchmark: name corrected: name new: [ self new threads: each ] ]
]

{ #category : 'threads' }
ILMicroProgram >> add [

	100 timesRepeat: [ self x: self x + 1 ].
	self assert: self x > 0
]

{ #category : 'running' }
ILMicroProgram >> run [
	"Main does not wait"

	threads timesRepeat: [ [ self add ] fork ]
]

{ #category : 'initialization' }
ILMicroProgram >> threads: anInteger [

	threads := anInteger.
	x := 0
]

{ #category : 'accessing' }
ILMicroProgram >> x [

	^ x
]

{ #category : 'accessing' }
ILMicroProgram >> x: anInteger [

	x := anInteger
]
