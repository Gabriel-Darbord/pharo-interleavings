"
I tell what a process that cannot go on waits for: which semaphore or mutex, who holds it when this can be known, and where in the code this is.
"
Class {
	#name : 'ILWait',
	#superclass : 'Object',
	#instVars : [
		'process',
		'run',
		'frames',
		'lock'
	],
	#category : 'Interleavings-Report',
	#package : 'Interleavings',
	#tag : 'Report'
}

{ #category : 'instance creation' }
ILWait class >> of: anILProcess in: anILRun [
	^ self new
		  setProcess: anILProcess run: anILRun;
		  yourself
]

{ #category : 'printing' }
ILWait >> describeOn: aStream [
	aStream << self state.
	frames ifNotEmpty: [ aStream << ', in '.
		frames do: [ :each | aStream << each description ] separatedBy: [ aStream << ', called from ' ] ]
]

{ #category : 'initialization' }
ILWait >> findLock [
	"The outermost object of Pharo that made the process wait, such as the monitor around the semaphore"

	ILFrame contextsFrom: process context do: [ :context |
			(ILFrame isSystem: context) ifFalse: [ ^ self ].
			({
				 Semaphore.
				 Mutex.
				 Monitor.
				 SharedQueue.
				 AtomicSharedQueue.
				 Delay } anySatisfy: [ :each | context receiver isKindOf: each ]) ifTrue: [ lock := context receiver ] ]
]

{ #category : 'accessing' }
ILWait >> holder [
	"The process that holds the mutex, or nil"

	(lock isKindOf: Mutex) ifFalse: [ ^ nil ].
	^ (lock instVarNamed: #owner) ifNotNil: [ :owner | run scheduler processFor: owner ]
]

{ #category : 'accessing' }
ILWait >> lock [
	"The object that made the process wait, or nil when it is not known"

	^ lock
]

{ #category : 'initialization' }
ILWait >> setProcess: anILProcess run: anILRun [
	process := anILProcess.
	run := anILRun.
	frames := ILFrame framesOf: process context.
	self findLock
]

{ #category : 'printing' }
ILWait >> state [

	| waited |
	process waitsFor ifNil: [ ^ ' is suspended' ].
	process isReady ifTrue: [
			^ (run scheduler readyProcesses includes: process)
				  ifTrue: [ ' waits for its turn' ]
				  ifFalse: [ ' was lost by the virtual machine, because the test resumed a process that was in a list already' ] ].
	self holder ifNotNil: [ :holder |
			^ holder == process
				  ifTrue: [ ' waits for a mutex that it holds itself' ]
				  ifFalse: [ ' waits for a mutex that {1} holds' format: { holder name } ] ].
	waited := (lock ifNil: [ process waitsFor ]) class name.
	^ ' waits for {1} {2}' format: {
			  (waited first isVowel
				   ifTrue: [ 'an' ]
				   ifFalse: [ 'a' ]).
			  waited }
]
