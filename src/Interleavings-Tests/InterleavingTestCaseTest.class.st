"
I test how the library is used from SUnit: a test case class, and messages for any other test.
"
Class {
	#name : 'InterleavingTestCaseTest',
	#superclass : 'TestCase',
	#category : 'Interleavings-Tests-Core',
	#package : 'Interleavings-Tests',
	#tag : 'Core'
}

{ #category : 'running' }
InterleavingTestCaseTest >> resultOf: aSymbol [
	^ (ILTestCaseExample selector: aSymbol) run
]

{ #category : 'tests' }
InterleavingTestCaseTest >> testMessageThatFails [
	"The text holds a test to keep, with the schedule in it"

	self
		should: [
			self assertInterleavings: [
				| account |
				account := ILAccountExample new.
				{ [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
				self assert: account balance equals: 2 ] ]
		raise: TestResult failure
		withExceptionDo: [ :failure | self assert: (failure messageText includesSubstring: 'startingWith: #(#(') ]
]

{ #category : 'tests' }
InterleavingTestCaseTest >> testMessageThatPasses [
	| report |
	report := self assertInterleavings: [
		          | account |
		          account := ILAccountExample new.
		          { [ account depositSafely: 1 ]. [ account depositSafely: 1 ] } inParallel.
		          self assert: account balance equals: 2 ].
	self assert: report isComplete
]

{ #category : 'tests' }
InterleavingTestCaseTest >> testScheduleOfOlderCode [
	"The step has another number now. The method is still the same"

	| test report schedule |
	test := [
	        | account |
	        account := ILAccountExample new.
	        { [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
	        account balance = 2 ].
	schedule := (InterleavingExplorer new check: test) schedule asArray deepCopy.
	schedule first at: 2 put: 100.
	report := InterleavingExplorer new
		          maxSchedules: 0;
		          randomSchedules: 0;
		          check: test startingWith: (InterleavingSchedule fromArray: schedule).
	self assert: report hasFailed.
	self assert: report schedule size equals: 1
]

{ #category : 'tests' }
InterleavingTestCaseTest >> testTermination [
	| account |
	self assertTermination: [ (account := ILAccountExample new) depositSafely: 1 ] then: [ account ifNotNil: [ account depositSafely: 1 ] ]
]

{ #category : 'tests' }
InterleavingTestCaseTest >> testTestThatFails [

	| result |
	result := self resultOf: #testDeposit.
	self assert: result failures size equals: 1.
	self assertEmpty: result errors
]

{ #category : 'tests' }
InterleavingTestCaseTest >> testTestThatIsSkipped [
	self assert: (self resultOf: #testSkipped) skipped size equals: 1
]

{ #category : 'tests' }
InterleavingTestCaseTest >> testTestThatPasses [
	self assert: (self resultOf: #testDepositSafely) passed size equals: 1
]
