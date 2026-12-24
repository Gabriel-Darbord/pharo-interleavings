"
I test how pharo-onnxruntime runs a model in the background when a process is terminated. An `ILNativeStandIn` takes the place of the C library, and keeps a book of the native objects.

The bugs:
- a process that asked for a run was terminated just after the run went into the queue. It let go of the model, and the run used it after its release;
- the process that reads what the model answered was terminated just after it got an output, and the output was released twice.
"
Class {
	#name : 'ILONNXRuntimeTest',
	#superclass : 'ILRealBugTest',
	#instVars : [
		'standIn',
		'runtime',
		'session'
	],
	#category : 'Interleavings-RealBugs',
	#package : 'Interleavings-RealBugs'
}

{ #category : 'running' }
ILONNXRuntimeTest >> newRuntime [
	"The names of the outputs are given to C by their address in memory, which a simulation cannot know. The stand-in does not read them"

	| class |
	class := (self foreignClass: #ORTRuntime) newAnonymousSubclass.
	class compile: 'cStringArrayFrom: aCollection

	^ nil -> nil'.
	^ class new
		  table: standIn;
		  yourself
]

{ #category : 'running' }
ILONNXRuntimeTest >> setUp [
	"The session has the state that it gets when it opens a file. This would take many more functions of the library"

	super setUp.
	standIn := ILNativeStandIn new.
	runtime := self newRuntime.
	runtime runQueue instVarNamed: #worker put: standIn.
	session := (self foreignClass: #ORTSession) new.
	session
		instVarNamed: #handle put: ((self foreignClass: #ORTHandle) new
				 runtime: runtime
				 address: (standIn make: 'session')
				 releaser: 'ReleaseSession'
				 description: 'session';
				 yourself);
		instVarNamed: #inputs put: #(  );
		instVarNamed: #inputsWithDefault put: #(  );
		instVarNamed: #outputs put: { ((self foreignClass: #ORTValueInfo) new
			 name: 'y' valueType: ((self foreignClass: #ORTTensorType) named: #float);
			 yourself) }
]

{ #category : 'tests' }
ILONNXRuntimeTest >> terminateReader [
	"Only when it has started: Pharo has no way to resume a process that was terminated before"

	| process |
	process := runtime runQueue instVarNamed: #dispatcher.
	(process isNil or: [ process isSuspended ]) ifFalse: [ process terminate ]
]

{ #category : 'tests' }
ILONNXRuntimeTest >> testProcessThatAsksIsTerminated [
	"Whether the run got into the queue or not, what it uses lives until its end. Its outputs are left to the garbage collector"

	self assertTermination: [ session runAsync: Dictionary new ] then: [
			session close.
			runtime runQueue unfinishedRuns do: [ :each | each awaitEnd ].
			self assertEmpty: standIn problems.
			self assertEmpty: (standIn alive copyWithout: 'output') ]
]

{ #category : 'tests' }
ILONNXRuntimeTest >> testProcessThatReadsIsTerminated [
	"The one that terminates it wakes up at any time, and is more urgent. Another process then takes over, and in the end everything is released, once"

	self assertInterleavings: [
			| run |
			[
				1 milliSecond wait.
				self terminateReader ] forkAt: Processor userInterruptPriority.
			run := session runAsync: Dictionary new.
			run awaitEnd.
			run discard.
			session close.
			self assertEmpty: standIn problems.
			self assertEmpty: standIn alive ]
]
