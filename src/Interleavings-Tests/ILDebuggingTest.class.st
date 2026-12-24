"
I check at which step a failing test stops, without opening a debugger.
"
Class {
	#name : 'ILDebuggingTest',
	#superclass : 'TestCase',
	#category : 'Interleavings-Tests-Report',
	#package : 'Interleavings-Tests',
	#tag : 'Report'
}

{ #category : 'helpers' }
ILDebuggingTest >> stop: aBlock do: anotherBlock [
	| explorer report debugging |
	explorer := InterleavingExplorer new.
	report := explorer check: aBlock.
	debugging := ILDebugging new explorer: explorer schedule: report schedule block: aBlock.
	anotherBlock value: debugging stop.
	debugging undo
]

{ #category : 'tests' }
ILDebuggingTest >> testAssertion [
	"The process that read the balance too early is about to write"

	self
		stop: [
			| account |
			account := ILAccountExample new.
			{ [ account deposit: 1 ]. [ account deposit: 2 ] } inParallel.
			account balance = 3 ]
		do: [ :process |
			self assert: process isSuspended.
			self assert: process suspendedContext method equals: ILAccountExample >> #balance:.
			self assert: process suspendedContext arguments equals: #( 1 ).
			self assert: process suspendedContext receiver balance equals: 2 ]
]

{ #category : 'tests' }
ILDebuggingTest >> testError [
	self
		stop: [
			| account |
			account := ILAccountExample new.
			{ [ account deposit: 1 ]. [ account deposit: 2 ] } inParallel.
			account balance < 3 ifTrue: [ self error: 'lost' ] ]
		do: [ :process | self assert: process suspendedContext selector equals: #error: ]
]

{ #category : 'tests' }
ILDebuggingTest >> testStepOverInTheDebugger [
	self
		stop: [
			| account |
			account := ILAccountExample new.
			{ [ account deposit: 1 ]. [ account deposit: 2 ] } inParallel.
			account balance = 3 ]
		do: [ :process |
			| context |
			context := process suspendedContext sender.
			process completeTo: context.
			self assert: context receiver balance equals: 1 ]
]
