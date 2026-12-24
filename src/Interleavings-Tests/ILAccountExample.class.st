"
I am an account whose `deposit:` loses money when two processes use it at the same time: each reads the balance, and the second write forgets the first one. `depositSafely:` holds a mutex meanwhile.
"
Class {
	#name : 'ILAccountExample',
	#superclass : 'Object',
	#instVars : [
		'balance',
		'mutex'
	],
	#category : 'Interleavings-Tests-Examples',
	#package : 'Interleavings-Tests',
	#tag : 'Examples'
}

{ #category : 'accessing' }
ILAccountExample >> balance [
	^ balance
]

{ #category : 'accessing' }
ILAccountExample >> balance: anInteger [
	balance := anInteger
]

{ #category : 'accessing' }
ILAccountExample >> deposit: anInteger [
	self balance: self balance + anInteger
]

{ #category : 'accessing' }
ILAccountExample >> depositSafely: anInteger [
	mutex critical: [ self deposit: anInteger ]
]

{ #category : 'initialization' }
ILAccountExample >> initialize [
	super initialize.
	balance := 0.
	mutex := Mutex new
]
