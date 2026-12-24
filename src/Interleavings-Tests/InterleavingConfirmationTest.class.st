"
I test that real processes fail as the simulated ones did, and that the image is as it was afterwards.
"
Class {
	#name : 'InterleavingConfirmationTest',
	#superclass : 'TestCase',
	#category : 'Interleavings-Tests-Core',
	#package : 'Interleavings-Tests',
	#tag : 'Core'
}

{ #category : 'tests' }
InterleavingConfirmationTest >> assertConfirmed: aBlock kind: aSymbol [
	| report confirmation |
	report := InterleavingExplorer new check: aBlock.
	self assert: report failure kind equals: aSymbol.
	confirmation := report confirm.
	self assert: confirmation isConfirmed description: [ confirmation printString ].
	self assert: confirmation failure kind equals: aSymbol
]

{ #category : 'accessing' }
InterleavingConfirmationTest >> defaultTimeLimit [
	"Real processes take their time, most of all those that never end"

	^ 1 minute
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testAssertion [
	self
		assertConfirmed: [
			| account |
			account := ILAccountExample new.
			{ [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
			account balance = 2 ]
		kind: #assertion
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testBlockOfAPlayground [
	"The place of the switch is in the block itself, which is in no method. It uses a variable that the Playground has declared"

	| variable report |
	variable := WorkspaceVariable key: #text.
	variable write: 'x'.
	report := OpalCompiler new
		          source: 'InterleavingExplorer new check: [
	| done |
	done := false.
	[ [ text size ] ensure: [ done := true ] ] valueWithin: 5 milliSeconds onTimeout: [ ].
	done ]';
		          bindings: { variable };
		          evaluate.
	self assert: report confirm isConfirmed
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testDeadlineOfTheProcessHeldUp [
	"The deadline stops the process that waits at a gate for it. The same process has to be held up once more after that"

	self
		assertConfirmed: [
				| account isLate |
				account := ILAccountExample new.
				isLate := false.
				{
					[
						[ self printString ] valueWithin: 5 milliSeconds onTimeout: [ isLate := true ].
						account deposit: 1 ].
					[ account deposit: 1 ] } inParallel.
				isLate not or: [ account balance = 2 ] ]
		kind: #assertion
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testDeadlock [
	self
		assertConfirmed: [
			| a b |
			a := Mutex new.
			b := Mutex new.
			{ [ a critical: [ b critical: [  ] ] ]. [ b critical: [ a critical: [  ] ] ] } inParallel ]
		kind: #deadlock
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testDelay [
	"The delay is over before the other process has done its work"

	self
		assertConfirmed: [
			| isDone seen |
			isDone := false.
			{ [ (Delay forMilliseconds: 50) wait. seen := isDone ]. [ self printString. isDone := true ] } inParallel.
			seen ]
		kind: #assertion
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testDelayWhileOthersWakeUp [
	"A process of the image wakes up again and again. Each time, the virtual machine puts the process that waits for the time to go by behind the others"

	| other |
	other := [ [ 45 milliSeconds wait ] repeat ] forkAt: thisProcess priority.
	[
		5 timesRepeat: [
				self
					assertConfirmed: [
							| isDone isThird seen |
							isDone := isThird := false.
							{
								[
									50 milliSeconds wait.
									seen := isDone and: [ isThird ] ].
								[
									self printString.
									isDone := true ].
								[ isThird := true ] } inParallel.
							seen ]
					kind: #assertion ] ] ensure: [ other terminate ]
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testError [
	self
		assertConfirmed: [
			| account |
			account := ILAccountExample new.
			{ [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
			account balance = 2 ifFalse: [ nil foo ] ]
		kind: #error
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testInterruptedInALoop [
	"The second process has to come between two turns of the loop"

	self
		assertConfirmed: [
			| turns seen |
			turns := 0.
			{ [ 1 to: 3 do: [ :each | turns := each ] ]. [ seen := turns ] } inParallel.
			seen ~= 2 ]
		kind: #assertion
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testNeverEnding [
	self
		assertConfirmed: [
			| isDone |
			isDone := false.
			[ isDone ] whileFalse: [ Processor yield ] ]
		kind: #endless
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testNothingToConfirm [
	self assert: (InterleavingExplorer new check: [ true ]) confirm isNil
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testProcessLeftBehind [
	self assertConfirmed: [ | semaphore | semaphore := Semaphore new. [ semaphore wait ] fork. true ] kind: #leftBehind
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testProcessResumedTwice [
	"Real processes are not tried: a broken list of processes would stay in Pharo"

	| confirmation |
	confirmation := (InterleavingExplorer new check: [
			                 | first second |
			                 first := [ ] newProcess.
			                 second := [ ] newProcess.
			                 first resume.
			                 second resume.
			                 first resume.
			                 Processor yield ]) confirm.
	self deny: confirmation isConfirmed.
	self assert: confirmation tries equals: 0.
	self assert: (confirmation printString includesSubstring: 'in a list already')
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testTerminatedByTwoOthers [

	self
		assertConfirmed: [
				| process |
				process := [ Semaphore new wait ] fork.
				Processor yield.
				{
					[ process terminate ].
					[ process terminate ] } inParallel ]
		kind: #error
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testTermination [
	| account report |
	report := InterleavingExplorer new
		          checkTermination: [
			          account := ILAccountExample new.
			          account deposit: 1 ]
		          then: [ account isNil or: [ account balance = 1 ] ].
	self assert: report confirm isConfirmed
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testTheMethodsArePutBack [
	| methods codes test |
	methods := [ { ILAccountExample >> #balance:. UnhandledError >> #defaultAction. Mutex >> #critical: } ].
	test := [
	        | account |
	        account := ILAccountExample new.
	        { [ account deposit: 1 ]. [ account deposit: 1 ] } inParallel.
	        account balance = 2 ].
	codes := methods value.
	self assertConfirmed: test kind: #assertion.
	methods value with: codes do: [ :now :before | self assert: now identicalTo: before ].
	self deny: (Process class includesSelector: #basicNew).
	self assert: test compiledBlock method identicalTo: thisContext method
]

{ #category : 'tests' }
InterleavingConfirmationTest >> testWhenTheFailureDoesNotComeAgain [
	"The failure is made up, as if the simulation were wrong"

	| confirmation |
	confirmation := InterleavingConfirmation new
		                explorer: InterleavingExplorer new
		                block: [ true ]
		                schedule: (InterleavingSchedule fromArray: #(  ))
		                failure: (InterleavingFailure kind: #assertion text: 'none' process: nil place: nil).
	confirmation confirm.
	self deny: confirmation isConfirmed.
	self assert: confirmation printString equals: 'Not confirmed by real processes in 20 tries'
]
