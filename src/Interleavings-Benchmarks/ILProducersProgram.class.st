"
I am `fanger01_ok.c`. Two producers and two consumers share a place for one item, and each has three turns.
"
Class {
	#name : 'ILProducersProgram',
	#superclass : 'ILCorrectProgram',
	#instVars : [
		'counter',
		'mutex',
		'condFull',
		'condEmpty',
		'itemCount'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILProducersProgram class >> ownBenchmarks [

	^ { (self benchmark: 'fanger01_ok' corrected: 'fanger01_ok') }
]

{ #category : 'threads' }
ILProducersProgram >> consume [
	"It looks at the size only once, as in SCTBench"

	3 timesRepeat: [
			mutex lock.
			self itemCount = 0 ifTrue: [ condEmpty waitWith: mutex ].
			condFull signal.
			self itemCount: self itemCount - 1.
			mutex unlock ]
]

{ #category : 'accessing' }
ILProducersProgram >> counter [

	^ counter
]

{ #category : 'accessing' }
ILProducersProgram >> counter: anInteger [

	counter := anInteger
]

{ #category : 'initialization' }
ILProducersProgram >> initialize [

	super initialize.
	counter := itemCount := 0.
	mutex := ILLock new.
	condFull := ILCondition new.
	condEmpty := ILCondition new
]

{ #category : 'accessing' }
ILProducersProgram >> itemCount [

	^ itemCount
]

{ #category : 'accessing' }
ILProducersProgram >> itemCount: anInteger [

	itemCount := anInteger
]

{ #category : 'threads' }
ILProducersProgram >> produce [

	3 timesRepeat: [
			mutex lock.
			[ self itemCount = 1 ] whileTrue: [ condFull waitWith: mutex ].
			self counter: self counter + 1.
			condEmpty signal.
			self itemCount: self itemCount + 1.
			mutex unlock ]
]

{ #category : 'running' }
ILProducersProgram >> run [

	{
		[ self produce ].
		[ self consume ].
		[ self produce ].
		[ self consume ] } inParallel
]
