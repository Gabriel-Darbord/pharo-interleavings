"
I am `arithmetic_prog_bad.c`. A producer and a consumer pass `n` items through a place for one, and the consumer adds up the numbers 1 to n. Main asserts that the sum is not n(n+1)/2, which is wrong under every schedule. `arithmetic_prog_ok.c` asserts that it is, for one more item.
"
Class {
	#name : 'ILArithmeticProgram',
	#superclass : 'ILProgram',
	#instVars : [
		'n',
		'num',
		'total',
		'flag',
		'mutex',
		'empty',
		'full'
	],
	#category : 'Interleavings-Benchmarks-Programs',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Programs'
}

{ #category : 'accessing' }
ILArithmeticProgram class >> ownBenchmarks [

	^ { (self benchmark: 'arithmetic_prog_bad' corrected: 'arithmetic_prog_ok') }
]

{ #category : 'threads' }
ILArithmeticProgram >> consume [

	| sum |
	sum := 0.
	1 to: n do: [ :each |
			mutex lock.
			[ self num = 0 ] whileTrue: [ full waitWith: mutex ].
			sum := sum + each.
			self num: self num - 1.
			mutex unlock.
			empty signal ].
	self total: self total + sum.
	self flagIsSet: true
]

{ #category : 'accessing' }
ILArithmeticProgram >> flagIsSet [

	^ flag
]

{ #category : 'accessing' }
ILArithmeticProgram >> flagIsSet: aBoolean [

	flag := aBoolean
]

{ #category : 'initialization' }
ILArithmeticProgram >> initialize [

	super initialize.
	num := total := 0.
	flag := false.
	mutex := ILLock new.
	empty := ILCondition new.
	full := ILCondition new
]

{ #category : 'accessing' }
ILArithmeticProgram >> num [

	^ num
]

{ #category : 'accessing' }
ILArithmeticProgram >> num: anInteger [

	num := anInteger
]

{ #category : 'threads' }
ILArithmeticProgram >> produce [

	n timesRepeat: [
			mutex lock.
			[ self num > 0 ] whileTrue: [ empty waitWith: mutex ].
			self num: self num + 1.
			mutex unlock.
			full signal ]
]

{ #category : 'running' }
ILArithmeticProgram >> run [

	n := 3.
	self runThreads.
	self flagIsSet ifTrue: [ self assert: self total ~= (n * (n + 1) / 2) ]
]

{ #category : 'running' }
ILArithmeticProgram >> runCorrected [

	n := 4.
	self runThreads.
	self flagIsSet ifTrue: [ self assert: self total = (n * (n + 1) / 2) ]
]

{ #category : 'running' }
ILArithmeticProgram >> runThreads [

	{
		[ self produce ].
		[ self consume ] } inParallel
]

{ #category : 'accessing' }
ILArithmeticProgram >> total [

	^ total
]

{ #category : 'accessing' }
ILArithmeticProgram >> total: anInteger [

	total := anInteger
]
