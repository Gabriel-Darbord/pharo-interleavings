"
I keep what the runs of one exploration have in common: the decoded code, the results of method lookups, and the places known to be shared by several processes.

I also decide which code is not run as it is written. The globals `Processor` and `Transcript`, and the scheduler of delays, are read from bindings of my own, so that the code under test never sees those of the image. A few methods, such as the default action of an unhandled error, are trapped and end the run.
"
Class {
	#name : 'ILLibrary',
	#superclass : 'Object',
	#instVars : [
		'codes',
		'lookups',
		'traps',
		'processorBinding',
		'transcriptBinding',
		'delayBinding',
		'bindings',
		'outsideNames',
		'allowedModules',
		'sharedLocations',
		'insiderClasses',
		'outsiderCount'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'accessing' }
ILLibrary >> allowModule: aString [

	allowedModules add: aString asString.
	self flush
]

{ #category : 'accessing' }
ILLibrary >> allowedModules [
	"The plugins whose primitives a run may call, each call as one step"

	^ allowedModules
]

{ #category : 'running' }
ILLibrary >> beginRun: aScheduler [
	"Each run has a processor of its own, and no delay yet"

	processorBinding value: aScheduler processor.
	transcriptBinding value: ILTranscript basicNew.
	delayBinding value: nil
]

{ #category : 'accessing' }
ILLibrary >> bindingFor: aLiteralVariable [
	"What the code under test reads in place of aLiteralVariable"

	^ bindings at: aLiteralVariable ifAbsent: [ aLiteralVariable ]
]

{ #category : 'accessing' }
ILLibrary >> codeFor: aCompiledCode [

	^ codes at: aCompiledCode ifAbsentPut: [ ILCode on: aCompiledCode library: self ]
]

{ #category : 'accessing' }
ILLibrary >> codeFor: aSelector in: aClass [
	"Answer nil when aClass does not understand aSelector"

	^ (lookups at: aClass ifAbsentPut: [ IdentityDictionary new ])
		  at: aSelector
		  ifAbsentPut: [ (aClass lookupSelector: aSelector) ifNotNil: [ :method | self codeOfMethod: method in: aClass ] ]
]

{ #category : 'accessing' }
ILLibrary >> codeOfMethod: aMethod in: aClass [

	aMethod isCompiledMethod ifFalse: [
		InterleavingLimit signal: aClass name , ' has an object in place of a method, which the library cannot run' ].
	^ self codeFor: aMethod
]

{ #category : 'accessing' }
ILLibrary >> delayBinding [

	^ delayBinding
]

{ #category : 'running' }
ILLibrary >> endRun [
	processorBinding value: nil.
	delayBinding value: nil
]

{ #category : 'accessing' }
ILLibrary >> flush [
	"Forget the methods, because one has changed"

	codes removeAll.
	lookups removeAll
]

{ #category : 'accessing' }
ILLibrary >> handlerFor: aCompiledCode [
	"The message with which a machine runs the primitive of aCompiledCode, or nil when there is nothing to run but its bytecodes"

	| primitive |
	traps at: aCompiledCode ifPresent: [ :selector | ^ selector ].
	primitive := aCompiledCode primitive.
	primitive = 0 ifTrue: [ ^ nil ].
	primitive = 117 ifTrue: [ ^ self handlerForNamed: aCompiledCode ].
	^ ILMachine handlerForPrimitive: primitive
]

{ #category : 'accessing' }
ILLibrary >> handlerForNamed: aCompiledCode [
	"The first literal of a named primitive holds the names of its plugin and of its function"

	| module function |
	module := (aCompiledCode literalAt: 1) first ifNil: [ '' ].
	function := (aCompiledCode literalAt: 1) second.
	(ILMachine clockFunctions includes: function) ifTrue: [ ^ #primitiveClock: ].
	function = #primitiveMakeUUID ifTrue: [ ^ #primitiveIdentifier: ].
	(module isEmpty and: [ function = #primitiveFFIIntegerAt ]) ifTrue: [ ^ #primitiveForeignInteger: ].
	((allowedModules includes: module asString) or: [ ILMachine isSafe: function of: module ]) ifFalse: [ ^ #primitiveOutside: ].
	^ (ILMachine isReader: function of: module)
		  ifTrue: [ #primitiveNamed: ]
		  ifFalse: [ #primitiveNamedWriter: ]
]

{ #category : 'initialization' }
ILLibrary >> initialize [

	super initialize.
	codes := IdentityDictionary new.
	lookups := IdentityDictionary new.
	traps := IdentityDictionary new.
	sharedLocations := Set new.
	outsideNames := WeakIdentityKeyDictionary new.
	outsiderCount := 0.
	insiderClasses := IdentityDictionary new.
	allowedModules := Set new.
	self initializeBindings.
	self initializeTraps
]

{ #category : 'initialization' }
ILLibrary >> initializeBindings [

	processorBinding := #Processor -> nil.
	transcriptBinding := #Transcript -> nil.
	delayBinding := #DelayScheduler -> nil.
	bindings := IdentityDictionary new.
	bindings
		at: (Smalltalk globals associationAt: #Processor) put: processorBinding;
		at: (Smalltalk globals associationAt: #Transcript) put: transcriptBinding;
		at: (Delay classPool associationAt: #Scheduler) put: delayBinding
]

{ #category : 'initialization' }
ILLibrary >> initializeTraps [
	"Pharo opens a debugger for an error, and suspends the process. It shows a notification to the user"

	{
		(UnhandledException -> #trapUnhandledError:).
		(UnhandledError -> #trapUnhandledError:).
		(SystemNotification -> #trapNotification:) } do: [ :each |
		each key compiledMethodAt: #defaultAction ifPresent: [ :method | traps at: method put: each value ] ifAbsent: [ ] ]
]

{ #category : 'accessing' }
ILLibrary >> isConstant: aBinding [

	^ aBinding value isBehavior
]

{ #category : 'accessing' }
ILLibrary >> isDelayBinding: aBinding [

	^ aBinding == delayBinding
]

{ #category : 'accessing' }
ILLibrary >> isInsider: aClass [
	"Whether the instances of aClass that a run makes are given to its scheduler"

	^ insiderClasses at: aClass ifAbsentPut: [ (aClass includesBehavior: Semaphore) or: [ aClass includesBehavior: Process ] ]
]

{ #category : 'accessing' }
ILLibrary >> nameOfOutsider: anObject [
	"A number for an object that existed before the runs, the same in each of them"

	^ outsideNames at: anObject ifAbsentPut: [ outsiderCount := outsiderCount + 1 ]
]

{ #category : 'accessing' }
ILLibrary >> processorBinding [

	^ processorBinding
]

{ #category : 'accessing' }
ILLibrary >> sharedLocations [
	"The keys of the locations that several processes were seen to use, with nothing to order them"

	^ sharedLocations
]

{ #category : 'accessing' }
ILLibrary >> sharedLocations: aSet [
	sharedLocations := aSet
]

{ #category : 'accessing' }
ILLibrary >> transcriptBinding [

	^ transcriptBinding
]
