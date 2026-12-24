"
I check that the library finds the bug of each program of SCTBench, and that it finds none in the versions without the bug.
"
Class {
	#name : 'ILProgramTest',
	#superclass : 'TestCase',
	#category : 'Interleavings-Benchmarks-Tests',
	#package : 'Interleavings-Benchmarks',
	#tag : 'Tests'
}

{ #category : 'tests' }
ILProgramTest >> defaultTimeLimit [

	^ 10 minutes
]

{ #category : 'tests' }
ILProgramTest >> testCorrectedProgramsDoNotFail [
	"Only the first schedules of each. An ILComparison tries more"

	ILProgram benchmarks do: [ :each |
			| report |
			report := InterleavingExplorer new
				          maxSchedules: 100;
				          randomSchedules: 100;
				          timeLimit: 1 second;
				          check: each correctedTest.
			self assert: report failure isNil description: [
					'{1}: {2}' format: {
							each name.
							report } ] ]
]

{ #category : 'tests' }
ILProgramTest >> testEachBugIsFound [

	ILProgram benchmarks select: [ :each | each hasBug ] thenDo: [ :each |
			| report |
			report := InterleavingExplorer new
				          timeLimit: self defaultTimeLimit;
				          check: each test.
			self assert: report failure isNotNil description: each name ]
]

{ #category : 'tests' }
ILProgramTest >> testWrongLockCannotFailWithoutBlock [
	"As it is in SCTBench. All schedules are tried, so this shows that Pharo cannot have the bug"

	| report |
	report := InterleavingExplorer new
		          maxSchedules: 100000;
		          timeLimit: self defaultTimeLimit;
		          check: [
				          (ILWrongLockProgram new ones: 1 others: 2) runWithoutBlock.
				          true ].
	self assert: report failure isNil.
	self assert: report isComplete
]
