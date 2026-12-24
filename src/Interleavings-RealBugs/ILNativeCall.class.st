"
I stand in for one call of the function Run of ONNX Runtime in a thread of its own, as the `ORTPendingCall` of pharo-onnxruntime does. A process plays the thread. It uses the arguments when it begins and when it ends, and takes any time in between.
"
Class {
	#name : 'ILNativeCall',
	#superclass : 'Object',
	#instVars : [
		'standIn',
		'arguments',
		'semaphore',
		'hasStarted'
	],
	#category : 'Interleavings-RealBugs',
	#package : 'Interleavings-RealBugs'
}

{ #category : 'testing' }
ILNativeCall >> hasStarted [

	^ hasStarted
]

{ #category : 'initialization' }
ILNativeCall >> standIn: aStandIn arguments: aCollection [

	standIn := aStandIn.
	arguments := aCollection.
	semaphore := Semaphore new.
	hasStarted := false
]

{ #category : 'calling' }
ILNativeCall >> start [

	hasStarted := true.
	[ self work ] fork
]

{ #category : 'calling' }
ILNativeCall >> wait [
	"The semaphore stays signaled for the next process"

	semaphore critical: [ ]
]

{ #category : 'private' }
ILNativeCall >> work [
	"The arguments begin with the session and the options, and end with the place for the address of the output"

	standIn
		use: arguments first;
		use: arguments second.
	Processor yield.
	standIn
		use: arguments first;
		use: arguments second.
	arguments last pointerAt: 1 put: (standIn make: 'output').
	semaphore signal
]
