"
Tests that InterleavingTestCaseTest runs. SUnit itself skips me, because one of them fails:

```smalltalk
(ILTestCaseExample selector: #testDeposit) run
```
"
Class {
	#name : 'ILTestCaseExample',
	#superclass : 'InterleavingTestCase',
	#instVars : [
		'account'
	],
	#category : 'Interleavings-Tests-Examples',
	#package : 'Interleavings-Tests',
	#tag : 'Examples'
}

{ #category : 'testing' }
ILTestCaseExample class >> isAbstract [
	^ true
]

{ #category : 'running' }
ILTestCaseExample >> setUp [
	super setUp.
	account := ILAccountExample new
]

{ #category : 'tests' }
ILTestCaseExample >> testDeposit [
	{ [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
	self assert: account balance equals: 2
]

{ #category : 'tests' }
ILTestCaseExample >> testDepositSafely [
	{ [ account depositSafely: 1 ]. [ account depositSafely: 1 ] } inParallel.
	self assert: account balance equals: 2
]

{ #category : 'tests' }
ILTestCaseExample >> testSkipped [
	self skip: 'not today'
]
