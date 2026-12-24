"
I stand in for the functions of the C library ONNX Runtime, because a simulation cannot run C. I understand what the `ORTFunctionTable` of pharo-onnxruntime does, for the few functions that a run of a model needs.

I do not compute anything. I keep a book of the native objects: which ones were made and not yet released. An object that is used after its release, or released twice, is a problem. In C it would crash the virtual machine, now or later.

The model has no input, and one output: a tensor of floats.

- `alive` maps the address of each native object that lives to what it is,
- `count` is how many were made,
- `problems` are strings.
"
Class {
	#name : 'ILNativeStandIn',
	#superclass : 'Object',
	#instVars : [
		'alive',
		'count',
		'problems'
	],
	#category : 'Interleavings-RealBugs',
	#package : 'Interleavings-RealBugs'
}

{ #category : 'accessing' }
ILNativeStandIn >> alive [
	"What the native objects are that nobody released"

	^ alive values
]

{ #category : 'calling' }
ILNativeStandIn >> call: aName with: arguments [
	"Most functions write their answer where the last argument points"

	(aName beginsWith: 'Release') ifTrue: [
			self release: arguments first.
			^ nil ].
	aName = 'CreateRunOptions' ifTrue: [ ^ arguments last pointerAt: 1 put: (self make: 'run options') ].
	self use: arguments first.
	aName = 'GetTypeInfo' ifTrue: [ ^ arguments last pointerAt: 1 put: (self make: 'type') ].
	aName = 'CastTypeInfoToTensorInfo' ifTrue: [ ^ arguments last pointerAt: 1 put: arguments first ].
	aName = 'TensorTypeAndShape_HasShape' ifTrue: [ ^ 0 ].
	(#( 'HasValue' 'GetOnnxTypeFromTypeInfo' 'GetTensorElementType' ) includes: aName) ifTrue: [
		^ arguments last int32AtOffset: 0 put: 1 ].
	aName = 'RunOptionsSetTerminate' ifTrue: [ ^ nil ].
	self error: 'There is no stand-in for ' , aName
]

{ #category : 'calling' }
ILNativeStandIn >> ensureInitialized [
	"I also stand in for the native thread"

	
]

{ #category : 'calling' }
ILNativeStandIn >> finish: aCall [
	"There is no status to check"

	
]

{ #category : 'initialization' }
ILNativeStandIn >> initialize [

	super initialize.
	alive := Dictionary new.
	count := 0.
	problems := OrderedCollection new
]

{ #category : 'objects' }
ILNativeStandIn >> make: aString [
	"Answer the address of a new native object"

	| address |
	count := count + 1.
	address := ExternalAddress new fromInteger: count * 4096.
	alive at: address put: aString.
	^ address
]

{ #category : 'calling' }
ILNativeStandIn >> pendingCall: aName with: arguments in: aWorker [

	^ ILNativeCall new
		  standIn: self arguments: arguments;
		  yourself
]

{ #category : 'accessing' }
ILNativeStandIn >> problems [

	^ problems
]

{ #category : 'objects' }
ILNativeStandIn >> release: anAddress [

	alive removeKey: anAddress ifAbsent: [ problems add: 'released twice' ]
]

{ #category : 'objects' }
ILNativeStandIn >> use: anAddress [

	(alive includesKey: anAddress) ifFalse: [ problems add: 'used after its release' ]
]
