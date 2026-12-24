"
I run compiled code of Pharo, one bytecode at a time, for processes that the virtual machine never sees. This is what lets the library alone decide which process goes on.

I work on the real contexts of the image, with real objects. Only the loop that reads the bytecodes is mine. The code of the image, such as `Process>>#terminate`, `Mutex>>#critical:` or `Exception>>#signal`, therefore runs as it is written in this version of Pharo.

At each place where the virtual machine could switch processes I ask my `ILScheduler`:
- as a method or a block begins, except for `ensure:` and `ifCurtailed:`;
- as a loop goes back.

A message that is answered by a primitive or by reading a variable is not such a place, and neither is arithmetic on small integers.
"
Class {
	#name : 'ILMachine',
	#superclass : 'Object',
	#instVars : [
		'library',
		'scheduler',
		'log',
		'changes',
		'context',
		'receiver',
		'pc',
		'code',
		'selectors',
		'operands',
		'nexts',
		'running',
		'logging',
		'concurrent',
		'points',
		'alarm',
		'failureCode',
		'error',
		'exhausted',
		'callers',
		'depth',
		'circular'
	],
	#classVars : [
		'PrimitiveHandlers'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'primitives' }
ILMachine class >> clockFunctions [
	^ #( #primitiveHighResClock )
]

{ #category : 'primitives' }
ILMachine class >> handlerForPrimitive: index [
	"The message that does primitive index. From 256 on, a method only answers a constant, and from 264 to 519 a variable. From 541 to 559 come the primitives of small floating point numbers"

	(index between: 264 and: 519) ifTrue: [ ^ #primitiveGetter: ].
	(index between: 256 and: 263) ifTrue: [ ^ #primitiveQuick: ].
	(index between: 541 and: 559) ifTrue: [ ^ #primitivePure: ].
	^ (PrimitiveHandlers ifNil: [ PrimitiveHandlers := self newPrimitiveHandlers ]) at: index ifAbsent: [ #primitiveOutside: ]
]

{ #category : 'primitives' }
ILMachine class >> isReader: aFunction of: aModule [
	"The functions that only read what they are given, and answer something new"

	aModule asString = 'LargeIntegers' ifTrue: [ ^ true ].
	^ #( #primitiveCompareString #primitiveFindFirstInString #primitiveFindSubstring #primitiveIndexOfAsciiInString
	     #primitiveStringHash #primitiveGetenv #primitiveGetEnvironmentAsByteArray #primitiveVMVersion #primitiveImageFormatVersion
	     #primitiveInterpreterSourceVersion ) includes: aFunction
]

{ #category : 'primitives' }
ILMachine class >> isSafe: aFunction of: aModule [
	"The plugins that only compute, and the questions about the image and its environment that always have the same answer"

	(#( 'LargeIntegers' 'MiscPrimitivePlugin' 'MD5Plugin' 'DSAPrims' 'FloatArrayPlugin' 'Matrix2x3Plugin' 'ZipPlugin' 'LocalePlugin' )
		 includes: aModule asString) ifTrue: [ ^ true ].
	^ aModule isEmpty and: [
			  #( #primitiveGetenv #primitiveGetEnvironmentAsByteArray #primitiveVMVersion #primitiveImageFormatVersion
			     #primitiveInterpreterSourceVersion ) includes: aFunction ]
]

{ #category : 'primitives' }
ILMachine class >> newPrimitiveHandlers [
	"Whatever is not named here is outside: the library does not know what it does"

	| handlers |
	handlers := Array new: 629 withAll: #primitiveOutside:.
	self primitiveGroups do: [ :group | group value do: [ :index | handlers at: index put: group key ] ].
	^ handlers
]

{ #category : 'primitives' }
ILMachine class >> primitiveGroups [
	"Primitives 1 to 59 are arithmetic. The others are named in the initialization of the virtual machine"

	^ {
		  (#primitivePure:
		   -> ((1 to: 59) asArray , #( 62 68 76 79 110 111 112 130 131 142 149 159 169 170 171 175 176 180 181 210 211 212 214 215 ))).
		  (#primitiveNew: -> #( 70 71 )).
		  (#primitiveCopy: -> #( 148 )).
		  (#primitiveFails: -> #( 19 172 185 186 187 198 199 )).
		  (#primitiveRead: -> #( 60 63 143 165 )).
		  (#primitiveWrite: -> #( 61 64 144 166 )).
		  (#primitiveReadNumber: -> (600 to: 614)).
		  (#primitiveWriteNumber: -> (615 to: 629)).
		  (#primitiveReadSlot: -> #( 73 173 )).
		  (#primitiveWriteSlot: -> #( 74 174 )).
		  (#primitiveReadAll: -> #( 132 156 158 168 )).
		  (#primitiveReadFlag: -> #( 163 183 )).
		  (#primitiveFlag: -> #( 164 184 )).
		  (#primitiveIdentityHash: -> #( 75 )).
		  (#primitiveReplace: -> #( 105 )).
		  (#primitiveFill: -> #( 145 )).
		  (#primitivePerform: -> #( 83 )).
		  (#primitivePerformWithArguments: -> #( 84 100 )).
		  (#primitiveExecuteMethod: -> #( 188 )).
		  (#primitiveTryPrimitive: -> #( 118 )).
		  (#primitiveBlockValue: -> #( 207 209 )).
		  (#primitiveBlockValueWithArguments: -> #( 208 )).
		  (#primitiveFlush: -> #( 89 116 119 )).
		  (#primitiveSignal: -> #( 85 )).
		  (#primitiveWait: -> #( 86 )).
		  (#primitiveResume: -> #( 87 )).
		  (#primitiveSuspend: -> #( 88 )).
		  (#primitiveYield: -> #( 167 )).
		  (#primitiveSenders: -> #( 195 196 197 )).
		  (#primitiveClock: -> #( 135 240 241 )).
		  (#primitiveTimer: -> #( 136 242 )).
		  (#primitiveParameter: -> #( 254 )) }
]

{ #category : 'primitives' }
ILMachine class >> resetPrimitives [
	"Read primitiveGroups again"

	<script>
	PrimitiveHandlers := nil
]

{ #category : 'sending' }
ILMachine >> activate: aCode numArgs: count [
	| new base |
	base := context stackPtr - count.
	new := Context newForMethod: aCode method.
	new setSender: context receiver: (context at: base) method: aCode method closure: nil startpc: aCode bodyPC.
	new stackp: aCode numTemps.
	1 to: count do: [ :index | new at: index put: (context at: base + index) ].
	context
		stackp: base - 1;
		pc: pc.
	self enter: new code: aCode
]

{ #category : 'sending' }
ILMachine >> activateBlock: aClosure withAll: arguments [
	"The arguments and the closure are off the stack already. Answer the code, for the caller to enter"

	| block new count |
	block := library codeFor: aClosure compiledBlock.
	count := arguments size.
	new := Context newForMethod: block method.
	new setSender: context receiver: aClosure receiver method: block method closure: aClosure startpc: block initialPC.
	new stackp: block numTemps.
	1 to: count do: [ :index | new at: index put: (arguments at: index) ].
	1 to: aClosure basicSize do: [ :index | new at: count + index put: (aClosure at: index) ].
	self enter: new code: block
]

{ #category : 'sending' }
ILMachine >> activateFailed: aCode numArgs: count [
	"The primitive could not be done, so the code of the method runs. It may begin by reading why"

	| new base |
	base := context stackPtr - count.
	new := Context newForMethod: aCode method.
	new setSender: context receiver: (context at: base) method: aCode method closure: nil startpc: aCode bodyPC.
	new stackp: aCode numTemps.
	1 to: count do: [ :index | new at: index put: (context at: base + index) ].
	aCode storesErrorCode ifTrue: [ new at: aCode numTemps put: failureCode ].
	context stackp: base - 1.
	self enter: new code: aCode
]

{ #category : 'accessing' }
ILMachine >> alarm: anInteger [
	"How many places where processes can switch a run may go through"

	alarm := anInteger
]

{ #category : 'primitives' }
ILMachine >> answer: anObject numArgs: count [
	"The primitive was done. Put its result in place of the receiver and the arguments"

	| base |
	base := context stackPtr - count.
	context stackp: base.
	context at: base put: anObject.
	^ true
]

{ #category : 'arithmetic' }
ILMachine >> areTwoIntegers [
	| top |
	top := context stackPtr.
	^ (context at: top) class == SmallInteger and: [ (context at: top - 1) class == SmallInteger ]
]

{ #category : 'primitives' }
ILMachine >> argument: index of: count [
	"0 is the receiver"

	^ context at: context stackPtr - count + index
]

{ #category : 'primitives' }
ILMachine >> argumentsOf: count [
	"A copy: they stay on the stack until the primitive is done"

	| arguments base |
	arguments := Array new: count.
	base := context stackPtr - count.
	1 to: count do: [ :index | arguments at: index put: (context at: base + index) ].
	^ arguments
]

{ #category : 'returning' }
ILMachine >> blockReturnConstant: anObject [
	self return: anObject
]

{ #category : 'returning' }
ILMachine >> blockReturnTop: unused [
	self return: context pop
]

{ #category : 'returning' }
ILMachine >> cannotReturn: anObject [
	self send: #cannotReturn: to: context withAll: { anObject }
]

{ #category : 'arithmetic' }
ILMachine >> classOf: aSend [
	context push: context pop class
]

{ #category : 'accessing' }
ILMachine >> compiledCode [
	"What the active process runs"

	^ context compiledCode
]

{ #category : 'sending' }
ILMachine >> completeStackOf: aContext [
	"When Pharo terminates a process that waits in critical:, it may let it go on after the ensure: there, although nothing answered. The bytecode that drops the answer then drops the last temporary variable. Each other process that terminates it too can do this once more. The virtual machine still finds the variables in memory, but a context forgets what is above its stack. An answer to drop has the same effect"

	| place |
	place := aContext pc ifNil: [ ^ self ].
	(code selectors at: place) == #pop: ifFalse: [ ^ self ].
	[ aContext stackPtr <= aContext method numTemps ] whileTrue: [ aContext push: nil ]
]

{ #category : 'accessing' }
ILMachine >> context [
	^ context
]

{ #category : 'sending' }
ILMachine >> dispatch: aCode selector: aSelector numArgs: count [
	aCode ifNil: [ ^ self doesNotUnderstand: aSelector numArgs: count ].
	aCode handler ifNil: [ ^ self activate: aCode numArgs: count ].
	failureCode := nil.
	context pc: pc.
	(self perform: aCode handler with: aCode) ifFalse: [ self activateFailed: aCode numArgs: count ]
]

{ #category : 'sending' }
ILMachine >> doesNotUnderstand: aSelector numArgs: count [
	| message |
	message := Message selector: aSelector arguments: (self popArguments: count).
	message lookupClass: context top class.
	context push: message.
	self
		dispatch: (library codeFor: #doesNotUnderstand: in: message lookupClass)
		selector: #doesNotUnderstand:
		numArgs: 1
]

{ #category : 'pushing' }
ILMachine >> duplicate: unused [
	context push: context top
]

{ #category : 'primitives - elements' }
ILMachine >> elementAt: index of: anObject [
	"Whatever is there now, or nil if that place does not exist"

	(anObject class isVariable and: [ index class == SmallInteger and: [ index between: 1 and: anObject basicSize ] ]) ifFalse: [ ^ nil ].
	^ anObject basicAt: index
]

{ #category : 'running' }
ILMachine >> enter: aContext code: aCode [
	"The virtual machine looks for interrupts here, before the first bytecode. Remember the caller and its code, for `returnTo:`"

	depth < 199
		ifTrue: [
			callers
				at: depth + 1 put: context;
				at: depth + 2 put: code.
			depth := depth + 2 ]
		ifFalse: [ depth := 0 ].
	context := aContext.
	receiver := aContext receiver.
	code := aCode.
	selectors := aCode selectors.
	operands := aCode operands.
	nexts := aCode nexts.
	pc := aCode bodyPC.
	aCode switchable ifTrue: [ self switchPoint ]
]

{ #category : 'accessing' }
ILMachine >> error [
	"The exception nothing handled, or nil"

	^ error
]

{ #category : 'running' }
ILMachine >> freeze [
	"The virtual machine never ends here, and looks for no interrupt either, so all of Pharo stops"

	circular := exhausted := true.
	self stop
]

{ #category : 'returning' }
ILMachine >> homeOf: aContext [
	"The context of the method in which the block of aContext was made, or nil"

	| home closure |
	home := aContext.
	[ (closure := home closure) isNil ] whileFalse: [ home := closure outerContext ifNil: [ ^ nil ] ].
	^ home
]

{ #category : 'arithmetic' }
ILMachine >> identical: aSend [
	self replaceTwoBy: (context at: context stackPtr - 1) == context top
]

{ #category : 'initialization' }
ILMachine >> initialize [

	super initialize.
	points := depth := 0.
	callers := Array new: 200.
	concurrent := logging := exhausted := running := circular := false
]

{ #category : 'accessing' }
ILMachine >> isExhausted [
	"Whether the run was stopped because it did not come to an end"

	^ exhausted
]

{ #category : 'accessing' }
ILMachine >> isFrozen [
	"Whether the run did not end after the virtual machine itself had to follow a circle of contexts or of processes"

	^ exhausted and: [ circular ]
]

{ #category : 'primitives - elements' }
ILMachine >> isWatched: anObject [
	"The contexts of a process are its own. Whoever looks at those of another one has suspended it first"

	^ logging and: [ anObject class ~~ Context ]
]

{ #category : 'jumping' }
ILMachine >> jumpIfFalse: target [
	| condition |
	condition := context pop.
	condition == false ifTrue: [ ^ pc := target ].
	condition == true ifFalse: [ self mustBeBoolean: condition ]
]

{ #category : 'jumping' }
ILMachine >> jumpIfTrue: target [
	| condition |
	condition := context pop.
	condition == true ifTrue: [ ^ pc := target ].
	condition == false ifFalse: [ self mustBeBoolean: condition ]
]

{ #category : 'jumping' }
ILMachine >> jumpTo: target [
	pc := target
]

{ #category : 'initialization' }
ILMachine >> library: aLibrary scheduler: aScheduler log: aLog changes: aChanges [
	library := aLibrary.
	scheduler := aScheduler.
	log := aLog.
	changes := aChanges
]

{ #category : 'running' }
ILMachine >> logging: aBoolean concurrent: anotherBoolean [
	"Nothing has to be watched while there is a single process, and nothing decided while no other one can go on"

	logging := aBoolean.
	concurrent := anotherBoolean
]

{ #category : 'jumping' }
ILMachine >> loopTo: target [
	"The virtual machine looks for interrupts here too"

	pc := target.
	self switchPoint
]

{ #category : 'jumping' }
ILMachine >> mustBeBoolean: anObject [
	self send: #mustBeBoolean to: anObject withAll: #(  )
]

{ #category : 'arithmetic' }
ILMachine >> notIdentical: aSend [
	self replaceTwoBy: (context at: context stackPtr - 1) ~~ context top
]

{ #category : 'private' }
ILMachine >> object: anObject instVarAt: index [
	<primitive: 73>
	^ self signalLimit: ' reads a variable that is not there'
]

{ #category : 'private' }
ILMachine >> object: anObject instVarAt: index put: value [
	"The primitive fails for an object that cannot be changed, such as a literal"

	<primitive: 74>
	^ self signalLimit: ' writes to an object that is read-only'
]

{ #category : 'primitives - errors' }
ILMachine >> originOf: aCode [
	"Where the code of a primitive is"

	aCode primitive = 117 ifTrue: [
			| names |
			names := aCode method literalAt: 1.
			^ '{1} of {2}' format: {
					  names second.
					  (names first isEmptyOrNil
						   ifTrue: [ 'the virtual machine' ]
						   ifFalse: [ names first ]) } ].
	aCode primitive = 120 ifTrue: [ ^ 'written in C' ].
	^ 'primitive ' , aCode primitive printString
]

{ #category : 'accessing' }
ILMachine >> place [
	"The method the active process is in, as a schedule names it"

	^ ILFrame placeOf: context compiledCode
]

{ #category : 'primitives - elements' }
ILMachine >> placesOf: anObject [
	"How many locations anObject has, at least one"

	| class |
	class := anObject class.
	class isPointers ifFalse: [ ^ 1 ].
	^ class instSize + anObject basicSize max: 1
]

{ #category : 'accessing' }
ILMachine >> points [
	"How many places where the virtual machine could have switched processes this run went through"

	^ points
]

{ #category : 'storing' }
ILMachine >> pop: unused [
	context pop
]

{ #category : 'private' }
ILMachine >> popArguments: count [
	| arguments base |
	count = 0 ifTrue: [ ^ #(  ) ].
	arguments := Array new: count.
	base := context stackPtr - count.
	1 to: count do: [ :index | arguments at: index put: (context at: base + index) ].
	context stackp: base.
	^ arguments
]

{ #category : 'storing' }
ILMachine >> popIntoLiteralVariable: aBinding [
	self put: context pop inBinding: aBinding
]

{ #category : 'storing' }
ILMachine >> popIntoReceiverVariable: index [
	self put: context pop at: index of: receiver
]

{ #category : 'storing' }
ILMachine >> popIntoRemote: place [
	self put: context pop inRemote: place
]

{ #category : 'storing' }
ILMachine >> popIntoTemporary: index [
	"Store first, and pop then. `Context class>>#contextEnsure:` makes contexts whose stack ends one below their last temporary, and the virtual machine does not mind"

	context at: index put: context top.
	context stackp: context stackPtr - 1
]

{ #category : 'primitives - sending' }
ILMachine >> primitiveBlockValue: aCode [

	| count closure arguments |
	count := aCode numArgs.
	closure := self argument: 0 of: count.
	((closure isKindOf: BlockClosure) and: [ closure numArgs = count ]) ifFalse: [ ^ false ].
	arguments := self popArguments: count.
	context pop.
	self activateBlock: closure withAll: arguments.
	aCode primitive = 209 ifFalse: [ self switchPoint ].
	^ true
]

{ #category : 'primitives - sending' }
ILMachine >> primitiveBlockValueWithArguments: aCode [

	| closure arguments |
	closure := self argument: 0 of: 1.
	arguments := self argument: 1 of: 1.
	((closure isKindOf: BlockClosure) and: [ arguments class == Array and: [ closure numArgs = arguments size ] ]) ifFalse: [
		^ false ].
	context stackp: context stackPtr - 2.
	self readAll: arguments.
	self activateBlock: closure withAll: arguments.
	self switchPoint.
	^ true
]

{ #category : 'primitives - time' }
ILMachine >> primitiveClock: aCode [
	"Milliseconds for primitive 135, which wraps, microseconds for 240 and 241, nanoseconds for the clock of the processor"

	| time |
	time := scheduler readClock.
	aCode primitive = 135 ifTrue: [ time := time // 1000 \\ 536870911 ].
	aCode primitive = 117 ifTrue: [ time := time * 1000 ].
	^ self answer: time numArgs: aCode numArgs
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveCopy: aCode [

	self readAll: (self argument: 0 of: 0).
	(self primitivePure: aCode) ifFalse: [ ^ false ].
	log create: context top.
	^ true
]

{ #category : 'primitives - sending' }
ILMachine >> primitiveExecuteMethod: aCode [
	| count target arguments method |
	count := aCode numArgs.
	target := self argument: count - 2 of: count.
	arguments := self argument: count - 1 of: count.
	method := self argument: count of: count.
	(method isCompiledMethod and: [ arguments class == Array and: [ method numArgs = arguments size ] ]) ifFalse: [ ^ false ].
	context stackp: context stackPtr - count - 1.
	context stackPtr + arguments size + 1 > code frameSize ifTrue: [ self signalLimit: ' executes a method with too many arguments' ].
	context push: target.
	arguments do: [ :each | context push: each ].
	self dispatch: (library codeFor: method) selector: method selector numArgs: arguments size.
	^ true
]

{ #category : 'primitives' }
ILMachine >> primitiveFails: aCode [
	^ false
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveFill: aCode [
	"Every element of an array of numbers"

	| target olds |
	target := self argument: 0 of: aCode numArgs.
	olds := (1 to: target basicSize) collect: [ :index | target basicAt: index ] as: Array.
	(self primitivePure: aCode) ifFalse: [ ^ false ].
	olds withIndexDo: [ :old :index | self wrote: index of: target from: old ].
	^ true
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveFlag: aCode [
	"Whether an object can be changed, or moved in memory. The primitive answers what it was before. A process that writes to the object notices the first of them"

	| count owner result |
	count := aCode numArgs.
	owner := self argument: count - 1 of: count.
	result := self receiver: (self argument: 0 of: count) tryPrimitive: aCode primitive withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	(self isWatched: owner) ifTrue: [ 1 to: (self placesOf: owner) do: [ :index | log write: owner slot: index ] ].
	changes
		object: [ :old | owner tryPrimitive: aCode primitive withArgs: { old } ]
		slot: 0
		from: result
		to: (self argument: count of: count).
	^ self answer: result numArgs: count
]

{ #category : 'primitives - sending' }
ILMachine >> primitiveFlush: aCode [
	"Some method changed"

	library flush.
	^ self primitivePure: aCode
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveForeignInteger: aCode [
	"integerOfObject:at:size:signed: reads from an array in the image, or through an address outside of it. Only the first one is under control"

	(self argument: 1 of: aCode numArgs) class == ByteArray ifFalse: [ ^ self primitiveOutside: aCode ].
	^ self primitiveNamed: aCode
]

{ #category : 'primitives' }
ILMachine >> primitiveGetter: aCode [
	| owner index |
	owner := context top.
	index := aCode primitive - 263.
	(logging and: [ owner class ~~ Context ]) ifTrue: [ log read: owner slot: index ].
	context at: context stackPtr put: (self object: owner instVarAt: index).
	^ true
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveIdentifier: aCode [
	"The plugin takes a UUID at random. This one is the same in each run, and different from the others of the run"

	| bytes number |
	bytes := self argument: 0 of: aCode numArgs.
	(bytes class == ByteArray and: [ bytes size = 16 ]) ifFalse: [ ^ false ].
	number := scheduler active nextKey << 64 + scheduler active nextKey.
	1 to: 16 do: [ :index |
			| old new |
			old := bytes at: index.
			new := number byteAt: index.
			index = 7 ifTrue: [ new := new \\ 16 + 16r40 ].
			index = 9 ifTrue: [ new := new \\ 64 + 16r80 ].
			new = old ifFalse: [
					bytes at: index put: new.
					self wrote: index of: bytes from: old ] ].
	logging ifTrue: [ log write: bytes slot: 1 ].
	^ self answer: bytes numArgs: aCode numArgs
]

{ #category : 'primitives' }
ILMachine >> primitiveIdentityHash: aCode [
	"An object gets its hash when somebody asks for it, and the virtual machine takes a random one. The library gives it one that is the same in each run, because the order of a set depends on it"

	| object |
	object := self argument: 0 of: aCode numArgs.
	aCode numArgs = 1 ifTrue: [ object := self argument: 1 of: 1 ].
	(object tryPrimitive: 161 withArgs: #(  )) == false ifTrue: [
		object tryPrimitive: 161 withArgs: { (scheduler active nextKey \\ 4194303 + 1) } ].
	^ self primitivePure: aCode
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveNamed: aCode [
	"A plugin that only computes, and only reads the collections it is given"

	| count arguments result |
	count := aCode numArgs.
	arguments := self argumentsOf: count.
	result := context tryNamedPrimitiveIn: aCode method for: (self argument: 0 of: count) withArgs: arguments.
	(context isPrimFailToken: result) ifTrue: [
			failureCode := result last.
			^ false ].
	logging ifTrue: [
		arguments do: [ :each | (each isCollection and: [ each class isPointers not ]) ifTrue: [ log write: each slot: 1 ] ] ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveNamedWriter: aCode [
	"A plugin may also write to the objects it is given, and to the strings and arrays of numbers they hold. It can do so before it fails"

	| snapshots isDone |
	snapshots := (0 to: aCode numArgs) flatCollect: [ :index | ILSnapshot of: (self argument: index of: aCode numArgs) ] as: Array.
	logging ifTrue: [ snapshots do: [ :each | self usedByPlugin: each object ] ].
	isDone := self primitiveNamed: aCode.
	snapshots do: [ :each | each changesDo: [ :object :index :old | self wroteAt: index of: object from: old ] ].
	^ isDone
]

{ #category : 'primitives' }
ILMachine >> primitiveNew: aCode [
	| count class result |
	count := aCode numArgs.
	class := self argument: 0 of: count.
	result := self receiver: class tryPrimitive: aCode primitive withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	log create: result.
	(library isInsider: class) ifTrue: [ scheduler adopt: result ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives - errors' }
ILMachine >> primitiveOutside: aCode [
	"A plugin, or something that changes the whole image"

	self signalLimit: (' calls {1}, which is {2}. The library cannot control what it does' format: {
			 aCode method printString.
			 (self originOf: aCode) })
]

{ #category : 'primitives' }
ILMachine >> primitiveParameter: aCode [
	"To read a parameter of the virtual machine, or all of them. With two arguments, it changes one"

	aCode numArgs > 1 ifTrue: [ ^ self primitiveOutside: aCode ].
	^ self primitivePure: aCode
]

{ #category : 'primitives - sending' }
ILMachine >> primitivePerform: aCode [
	"The selector is the first argument. Take it out of the stack, and send"

	| count selector base |
	count := aCode numArgs.
	selector := self argument: 1 of: count.
	(selector isSymbol and: [ selector numArgs = (count - 1) ]) ifFalse: [ ^ false ].
	base := context stackPtr - count.
	base + 1 to: base + count - 1 do: [ :index | context at: index put: (context at: index + 1) ].
	context pop.
	self dispatch: (library codeFor: selector in: (context at: base) class) selector: selector numArgs: count - 1.
	^ true
]

{ #category : 'primitives - sending' }
ILMachine >> primitivePerformWithArguments: aCode [
	"perform:withArguments: with or without a class to start in, and the forms of a mirror, which take the receiver first"

	| count mirrored target selector arguments class |
	count := aCode numArgs.
	mirrored := count - (aCode primitive = 84
			             ifTrue: [ 2 ]
			             ifFalse: [ 3 ]).
	target := self argument: mirrored of: count.
	selector := self argument: mirrored + 1 of: count.
	arguments := self argument: mirrored + 2 of: count.
	class := aCode primitive = 84
		         ifTrue: [ target class ]
		         ifFalse: [ self argument: mirrored + 3 of: count ].
	(selector isSymbol and: [ arguments class == Array and: [ selector numArgs = arguments size and: [ target class includesBehavior: class ] ] ])
		ifFalse: [ ^ false ].
	context stackp: context stackPtr - count - 1.
	self readAll: arguments.
	self send: selector to: target withAll: arguments in: class.
	^ true
]

{ #category : 'primitives' }
ILMachine >> primitivePure: aCode [
	"Nothing another process could notice"

	| count result |
	count := aCode numArgs.
	result := self
		          receiver: (self argument: 0 of: count)
		          tryPrimitive: aCode primitive
		          withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives' }
ILMachine >> primitiveQuick: aCode [
	"These answer the receiver or a constant"

	| index |
	index := aCode primitive - 256.
	index = 0 ifTrue: [ ^ true ].
	^ self answer: (#( true false nil -1 0 1 2 ) at: index) numArgs: 0
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveRead: aCode [
	"at: and its like, for objects and for strings"

	| count owner index result |
	count := aCode numArgs.
	owner := self argument: count - 1 of: count.
	index := self argument: count of: count.
	result := self receiver: (self argument: 0 of: count) tryPrimitive: aCode primitive withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	(self isWatched: owner) ifTrue: [ log read: owner slot: (self slotOfElement: index of: owner) ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveReadAll: aCode [
	"Copies and comparisons"

	self readAll: (self argument: 0 of: aCode numArgs).
	aCode numArgs > 0 ifTrue: [ self readAll: (self argument: 1 of: aCode numArgs) ].
	^ self primitivePure: aCode
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveReadFlag: aCode [

	| owner |
	owner := self argument: aCode numArgs of: aCode numArgs.
	(self isWatched: owner) ifTrue: [ log read: owner slot: 1 ].
	^ self primitivePure: aCode
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveReadNumber: aCode [
	"A number or an address of several bytes, read from an array in the image. Memory outside the image has other primitives, which stay a limit"

	| count result |
	count := aCode numArgs.
	self readAll: (self argument: 0 of: count).
	result := self receiver: (self argument: 0 of: count) tryPrimitive: aCode primitive withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	result class isImmediateClass ifFalse: [ log create: result ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveReadSlot: aCode [
	"instVarAt: and its like"

	| count owner index result |
	count := aCode numArgs.
	owner := self argument: count - 1 of: count.
	index := self argument: count of: count.
	result := self receiver: (self argument: 0 of: count) tryPrimitive: aCode primitive withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	(self isWatched: owner) ifTrue: [ log read: owner slot: index ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveReplace: aCode [
	"replaceFrom: start to: stop with: source startingAt: first"

	| target start stop source first olds result |
	target := self argument: 0 of: 4.
	start := self argument: 1 of: 4.
	stop := self argument: 2 of: 4.
	source := self argument: 3 of: 4.
	first := self argument: 4 of: 4.
	({ start. stop. first } allSatisfy: [ :each | each class == SmallInteger ]) ifFalse: [ ^ false ].
	olds := (start to: stop) collect: [ :index | self elementAt: index of: target ] as: Array.
	result := self receiver: target tryPrimitive: aCode primitive withArguments: (self argumentsOf: 4).
	result == self ifTrue: [ ^ false ].
	self replaced: target from: olds startingAt: start with: source startingAt: first.
	^ self answer: result numArgs: 4
]

{ #category : 'primitives - processes' }
ILMachine >> primitiveResume: aCode [
	^ scheduler resume: context top
]

{ #category : 'primitives - processes' }
ILMachine >> primitiveSenders: aCode [
	"To look through the senders of a context. When they form a circle, the code of Pharo does the same, one step at a time"

	circular := circular or: [ ILFrame isCircle: context top ].
	^ circular not and: [ self primitivePure: aCode ]
]

{ #category : 'primitives - processes' }
ILMachine >> primitiveSignal: aCode [
	(context top isKindOf: Semaphore) ifFalse: [ ^ false ].
	scheduler signal: context top.
	^ true
]

{ #category : 'primitives - processes' }
ILMachine >> primitiveSuspend: aCode [
	| process |
	process := context top.
	process == scheduler active process ifTrue: [
		context at: context stackPtr put: nil.
		scheduler suspendActive.
		^ true ].
	^ (scheduler suspend: process)
		  ifNil: [ false ]
		  ifNotNil: [ :list | self answer: list numArgs: 0 ]
]

{ #category : 'primitives - time' }
ILMachine >> primitiveTimer: aCode [
	"The library knows from the delays themselves when the next one expires"

	| semaphore |
	semaphore := self argument: aCode numArgs - 1 of: aCode numArgs.
	scheduler timerSemaphore: semaphore.
	^ self answer: (self argument: 0 of: aCode numArgs) numArgs: aCode numArgs
]

{ #category : 'primitives - sending' }
ILMachine >> primitiveTryPrimitive: aCode [
	"Only what computes. Whatever changes the schedule has to come from its own method"

	| count target index arguments result |
	count := aCode numArgs.
	target := self argument: count - 2 of: count.
	index := self argument: count - 1 of: count.
	arguments := self argument: count of: count.
	(ILMachine handlerForPrimitive: index) == #primitivePure: ifFalse: [ ^ self primitiveOutside: aCode ].
	result := self receiver: target tryPrimitive: index withArguments: arguments.
	result == self ifTrue: [ ^ false ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives - processes' }
ILMachine >> primitiveWait: aCode [
	(context top isKindOf: Semaphore) ifFalse: [ ^ false ].
	scheduler wait: context top.
	^ true
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveWrite: aCode [
	| count owner index old result |
	count := aCode numArgs.
	owner := self argument: count - 2 of: count.
	index := self argument: count - 1 of: count.
	old := self elementAt: index of: owner.
	result := self receiver: (self argument: 0 of: count) tryPrimitive: aCode primitive withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	self wrote: index of: owner from: old.
	^ self answer: result numArgs: count
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveWriteNumber: aCode [
	"A number or an address of several bytes, written into an array in the image"

	| count owner offset places olds result |
	count := aCode numArgs.
	owner := self argument: 0 of: count.
	offset := self argument: 1 of: count.
	offset class == SmallInteger ifFalse: [ ^ false ].
	places := owner class isBytes
		          ifTrue: [ (offset + 1 max: 1) to: (offset + 8 min: owner basicSize) ]
		          ifFalse: [ 1 to: owner basicSize ].
	olds := places collect: [ :index | owner basicAt: index ] as: Array.
	result := self receiver: owner tryPrimitive: aCode primitive withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	places with: olds do: [ :index :old | (owner basicAt: index) = old ifFalse: [ self wrote: index of: owner from: old ] ].
	logging ifTrue: [ log write: owner slot: 1 ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives - elements' }
ILMachine >> primitiveWriteSlot: aCode [
	| count owner index old result |
	count := aCode numArgs.
	owner := self argument: count - 2 of: count.
	index := self argument: count - 1 of: count.
	old := [ owner instVarAt: index ] on: Error do: [ nil ].
	result := self receiver: (self argument: 0 of: count) tryPrimitive: aCode primitive withArguments: (self argumentsOf: count).
	result == self ifTrue: [ ^ false ].
	owner class == Context ifFalse: [
		logging ifTrue: [ log write: owner slot: index ].
		changes object: owner slot: index from: old to: result ].
	^ self answer: result numArgs: count
]

{ #category : 'primitives - processes' }
ILMachine >> primitiveYield: aCode [
	scheduler yield.
	^ true
]

{ #category : 'pushing' }
ILMachine >> pushArrayOf: size [
	context push: (log create: (self popArguments: size))
]

{ #category : 'pushing' }
ILMachine >> pushClosure: aTemplate [
	| closure count base |
	count := aTemplate numCopied.
	closure := FullBlockClosure new: count.
	base := context stackPtr - count.
	1 to: count do: [ :index | closure at: index put: (context at: base + index) ].
	context stackp: base.
	closure
		compiledBlock: aTemplate block;
		numArgs: aTemplate block numArgs;
		receiver: (aTemplate receiverOnStack
				 ifTrue: [ context pop ]
				 ifFalse: [ receiver ]).
	aTemplate ignoresOuterContext ifFalse: [ closure outerContext: context ].
	context push: closure
]

{ #category : 'pushing' }
ILMachine >> pushConstant: anObject [
	context push: anObject
]

{ #category : 'pushing' }
ILMachine >> pushDelayScheduler: aBinding [
	"The scheduler of delays is made when the code under test needs one. Its process then runs until it waits, and this bytecode is run again"

	aBinding value ifNotNil: [ :value | ^ context push: value ].
	pc := pc - 1.
	[ (operands at: pc) == aBinding ] whileFalse: [ pc := pc - 1 ].
	aBinding value: scheduler startDelays
]

{ #category : 'pushing' }
ILMachine >> pushLiteralVariable: aBinding [
	logging ifTrue: [ log read: aBinding slot: 2 ].
	context push: aBinding value
]

{ #category : 'pushing' }
ILMachine >> pushNewArray: size [
	context push: (log create: (Array new: size))
]

{ #category : 'pushing' }
ILMachine >> pushReceiver: unused [
	context push: receiver
]

{ #category : 'pushing' }
ILMachine >> pushReceiverVariable: index [
	(logging and: [ receiver class ~~ Context ]) ifTrue: [ log read: receiver slot: index ].
	context push: (self object: receiver instVarAt: index)
]

{ #category : 'pushing' }
ILMachine >> pushRemote: place [
	| vector index |
	vector := context at: (place bitAnd: 255).
	index := place bitShift: -8.
	logging ifTrue: [ log read: vector slot: index ].
	context push: (vector at: index)
]

{ #category : 'pushing' }
ILMachine >> pushTemporary: index [
	| top |
	top := context stackPtr + 1.
	context stackp: top.
	context at: top put: (context at: index)
]

{ #category : 'pushing' }
ILMachine >> pushThisContext: unused [
	context push: context
]

{ #category : 'pushing' }
ILMachine >> pushThisProcess: unused [
	context push: scheduler active process
]

{ #category : 'pushing' }
ILMachine >> pushValueOf: aBinding [
	context push: aBinding value
]

{ #category : 'storing' }
ILMachine >> put: anObject at: index of: owner [
	owner class == Context ifFalse: [
		logging ifTrue: [ log write: owner slot: index ].
		changes object: owner slot: index from: (self object: owner instVarAt: index) to: anObject ].
	self object: owner instVarAt: index put: anObject
]

{ #category : 'storing' }
ILMachine >> put: anObject inBinding: aBinding [
	logging ifTrue: [ log write: aBinding slot: 2 ].
	changes object: aBinding slot: 0 from: aBinding value to: anObject.
	aBinding value: anObject
]

{ #category : 'storing' }
ILMachine >> put: anObject inRemote: place [
	| vector index |
	vector := context at: (place bitAnd: 255).
	index := place bitShift: -8.
	logging ifTrue: [ log write: vector slot: index ].
	changes object: vector slot: index from: (vector at: index) to: anObject.
	vector at: index put: anObject
]

{ #category : 'primitives - elements' }
ILMachine >> readAll: anObject [
	"Every variable and element"

	| class |
	(self isWatched: anObject) ifFalse: [ ^ self ].
	class := anObject class.
	class isImmediateClass ifTrue: [ ^ self ].
	class isPointers ifFalse: [ ^ log read: anObject slot: 1 ].
	1 to: class instSize + anObject basicSize do: [ :index | log read: anObject slot: index ]
]

{ #category : 'primitives' }
ILMachine >> receiver: anObject tryPrimitive: index withArguments: arguments [
	"Answer what the primitive answers, or myself when it fails. The form that takes the receiver as an argument does not work in the virtual machine of Pharo 13"

	| result |
	result := anObject tryPrimitive: index withArgs: arguments.
	(result class == Array and: [ context isPrimFailToken: result ]) ifFalse: [ ^ result ].
	failureCode := result last.
	^ self
]

{ #category : 'arithmetic' }
ILMachine >> replaceTwoBy: anObject [
	| top |
	top := context stackPtr.
	context stackp: top - 1.
	context at: top - 1 put: anObject
]

{ #category : 'primitives - elements' }
ILMachine >> replaced: target from: olds startingAt: start with: source startingAt: first [
	olds withIndexDo: [ :old :offset |
		(self isWatched: source) ifTrue: [ log read: source slot: (self slotOfElement: first + offset - 1 of: source) ].
		self wrote: start + offset - 1 of: target from: old ]
]

{ #category : 'running' }
ILMachine >> resumeContext: aContext [
	"Another process goes on, or this one somewhere else"

	depth := 0.
	self returnTo: aContext
]

{ #category : 'returning' }
ILMachine >> return: anObject [
	"To the sender. A context that has returned has no program counter left, and some code of Pharo looks at that"

	| sender |
	sender := context sender.
	(sender isNil or: [ sender isDead ]) ifTrue: [ ^ self cannotReturn: anObject ].
	context terminate.
	sender push: anObject.
	self returnTo: sender
]

{ #category : 'returning' }
ILMachine >> returnConstant: anObject [
	self returnFromMethod: anObject
]

{ #category : 'returning' }
ILMachine >> returnFromMethod: anObject [
	"From a block, this leaves the method the block was written in. The blocks of `ensure:` on the way have to run first"

	| home unwind each next count |
	context closure ifNil: [ ^ self return: anObject ].
	home := self homeOf: context.
	home ifNil: [ ^ self cannotReturn: anObject ].
	each := context.
	count := 0.
	[
		(unwind isNil and: [ each isUnwindContext ]) ifTrue: [ unwind := each ].
		each == home ] whileFalse: [
			each := each sender.
			each ifNil: [ ^ self cannotReturn: anObject ].
			count := count + 1.
			(count = 1000 and: [ ILFrame isCircle: each ]) ifTrue: [ ^ self freeze ] ].
	unwind ifNotNil: [
			^ self send: #aboutToReturn:through: to: context withAll: {
					  anObject.
					  unwind } ].
	next := home sender.
	(next isNil or: [ next isDead ]) ifTrue: [ ^ self cannotReturn: anObject ].
	context terminateTo: next.
	context terminate.
	next push: anObject.
	self resumeContext: next
]

{ #category : 'returning' }
ILMachine >> returnReceiver: unused [
	self returnFromMethod: receiver
]

{ #category : 'returning' }
ILMachine >> returnTo: aContext [
	"As resumeContext:, without a search when aContext is the caller"

	(depth > 0 and: [ (callers at: depth - 1) == aContext ])
		ifTrue: [
				code := callers at: depth.
				depth := depth - 2 ]
		ifFalse: [
				code := library codeFor: aContext compiledCode.
				depth := 0.
				self completeStackOf: aContext ].
	pc := aContext pc ifNil: [ ^ self signalLimit: ' returns to a method that is over, where the virtual machine crashes' ].
	context := aContext.
	receiver := aContext receiver.
	selectors := code selectors.
	operands := code operands.
	nexts := code nexts
]

{ #category : 'returning' }
ILMachine >> returnTop: unused [
	self returnFromMethod: context pop
]

{ #category : 'running' }
ILMachine >> run [
	| here |
	running := true.
	[ running ] whileTrue: [
		here := pc.
		pc := nexts at: here.
		self perform: (selectors at: here) with: (operands at: here) ]
]

{ #category : 'sending' }
ILMachine >> send: aSend [
	| count class |
	count := aSend numArgs.
	class := (context at: context stackPtr - count) class.
	class == aSend cachedClass ifFalse: [
		aSend remember: (library codeFor: aSend selector in: class) for: class ].
	self dispatch: aSend cachedCode selector: aSend selector numArgs: count
]

{ #category : 'sending' }
ILMachine >> send: aSelector to: anObject withAll: arguments [
	"What the virtual machine sends by itself"

	context push: anObject.
	arguments do: [ :each | context push: each ].
	self dispatch: (library codeFor: aSelector in: anObject class) selector: aSelector numArgs: arguments size
]

{ #category : 'primitives - sending' }
ILMachine >> send: aSelector to: anObject withAll: arguments in: aClass [
	"The stack of a context has room for a few values only"

	context stackPtr + arguments size + 1 > code frameSize ifTrue: [ self signalLimit: ' performs a message with too many arguments' ].
	context push: anObject.
	arguments do: [ :each | context push: each ].
	self dispatch: (library codeFor: aSelector in: aClass) selector: aSelector numArgs: arguments size
]

{ #category : 'arithmetic' }
ILMachine >> sendAdd: aSend [
	| top result |
	top := context stackPtr.
	((context at: top) class == SmallInteger and: [ (context at: top - 1) class == SmallInteger ]) ifFalse: [ ^ self send: aSend ].
	result := (context at: top - 1) + (context at: top).
	result class == SmallInteger ifFalse: [ ^ self send: aSend ].
	context stackp: top - 1.
	context at: top - 1 put: result
]

{ #category : 'arithmetic' }
ILMachine >> sendAt: aSend [
	| top owner index |
	top := context stackPtr.
	owner := context at: top - 1.
	index := context at: top.
	(owner class == Array and: [ index class == SmallInteger and: [ index between: 1 and: owner size ] ]) ifFalse: [ ^ self send: aSend ].
	logging ifTrue: [ log read: owner slot: index ].
	self replaceTwoBy: (owner at: index)
]

{ #category : 'arithmetic' }
ILMachine >> sendAtPut: aSend [
	| top owner index value |
	top := context stackPtr.
	owner := context at: top - 2.
	index := context at: top - 1.
	(owner class == Array and: [ index class == SmallInteger and: [ (index between: 1 and: owner size) and: [ owner isReadOnlyObject not ] ] ])
		ifFalse: [ ^ self send: aSend ].
	value := context at: top.
	logging ifTrue: [ log write: owner slot: index ].
	changes object: owner slot: index from: (owner at: index) to: value.
	owner at: index put: value.
	context stackp: top - 2.
	context at: top - 2 put: value
]

{ #category : 'sending' }
ILMachine >> sendDirectedSuper: aSend [
	| class |
	class := context pop superclass.
	self dispatch: (library codeFor: aSend selector in: class) selector: aSend selector numArgs: aSend numArgs
]

{ #category : 'arithmetic' }
ILMachine >> sendEqual: aSend [
	self areTwoIntegers ifFalse: [ ^ self send: aSend ].
	self replaceTwoBy: (context at: context stackPtr - 1) == context top
]

{ #category : 'arithmetic' }
ILMachine >> sendGreater: aSend [
	self areTwoIntegers ifFalse: [ ^ self send: aSend ].
	self replaceTwoBy: (context at: context stackPtr - 1) > context top
]

{ #category : 'arithmetic' }
ILMachine >> sendGreaterOrEqual: aSend [
	self areTwoIntegers ifFalse: [ ^ self send: aSend ].
	self replaceTwoBy: (context at: context stackPtr - 1) >= context top
]

{ #category : 'arithmetic' }
ILMachine >> sendLess: aSend [
	self areTwoIntegers ifFalse: [ ^ self send: aSend ].
	self replaceTwoBy: (context at: context stackPtr - 1) < context top
]

{ #category : 'arithmetic' }
ILMachine >> sendLessOrEqual: aSend [
	self areTwoIntegers ifFalse: [ ^ self send: aSend ].
	self replaceTwoBy: (context at: context stackPtr - 1) <= context top
]

{ #category : 'arithmetic' }
ILMachine >> sendNotEqual: aSend [
	self areTwoIntegers ifFalse: [ ^ self send: aSend ].
	self replaceTwoBy: (context at: context stackPtr - 1) ~~ context top
]

{ #category : 'arithmetic' }
ILMachine >> sendSubtract: aSend [
	| top result |
	top := context stackPtr.
	((context at: top) class == SmallInteger and: [ (context at: top - 1) class == SmallInteger ]) ifFalse: [ ^ self send: aSend ].
	result := (context at: top - 1) - (context at: top).
	result class == SmallInteger ifFalse: [ ^ self send: aSend ].
	context stackp: top - 1.
	context at: top - 1 put: result
]

{ #category : 'sending' }
ILMachine >> sendSuper: aSend [
	aSend cachedCode ifNil: [ aSend remember: (library codeFor: aSend selector in: aSend startClass) for: nil ].
	self dispatch: aSend cachedCode selector: aSend selector numArgs: aSend numArgs
]

{ #category : 'private' }
ILMachine >> signalLimit: aString [
	"The test did something the library cannot control"

	InterleavingLimit new
		place: self place;
		signal: self place , aString
]

{ #category : 'pushing' }
ILMachine >> skip: unused [
]

{ #category : 'primitives - elements' }
ILMachine >> slotOfElement: index of: anObject [
	"The elements of an object without pointers, such as a string, count as one location"

	| class |
	class := anObject class.
	^ class isPointers
		  ifTrue: [ class instSize + index ]
		  ifFalse: [ 1 ]
]

{ #category : 'running' }
ILMachine >> stop [
	running := false
]

{ #category : 'storing' }
ILMachine >> storeIntoLiteralVariable: aBinding [
	self put: context top inBinding: aBinding
]

{ #category : 'storing' }
ILMachine >> storeIntoReceiverVariable: index [
	self put: context top at: index of: receiver
]

{ #category : 'storing' }
ILMachine >> storeIntoRemote: place [
	self put: context top inRemote: place
]

{ #category : 'storing' }
ILMachine >> storeIntoTemporary: index [
	context at: index put: context top
]

{ #category : 'running' }
ILMachine >> suspendContext [
	"Answer the context of the active process, ready to be gone on with"

	context pc: pc.
	^ context
]

{ #category : 'running' }
ILMachine >> switchPoint [
	points := points + 1.
	points > alarm ifTrue: [
		exhausted := true.
		^ self stop ].
	concurrent ifTrue: [ scheduler atSwitchPoint ]
]

{ #category : 'primitives - errors' }
ILMachine >> trapNotification: aCode [
	"Pharo would tell the user, or write to the console. The answer is what a notification answers that nobody handles"

	^ self answer: nil numArgs: 0
]

{ #category : 'primitives - errors' }
ILMachine >> trapUnhandledError: aCode [
	"Pharo would open a debugger and suspend the process"

	error := context top.
	self stop.
	^ true
]

{ #category : 'jumping' }
ILMachine >> unknownBytecode: byte [
	self signalLimit: ' has a bytecode the library does not know, ' , byte printString
]

{ #category : 'primitives - elements' }
ILMachine >> usedByPlugin: anObject [
	"Nobody knows which elements of a string it read or wrote, and they count as one location"

	anObject class isPointers ifTrue: [ ^ self readAll: anObject ].
	log write: anObject slot: 1
]

{ #category : 'primitives - elements' }
ILMachine >> wrote: index of: anObject from: old [
	anObject class == Context ifTrue: [ ^ self ].
	logging ifTrue: [ log write: anObject slot: (self slotOfElement: index of: anObject) ].
	anObject class isPointers
		ifTrue: [ changes object: anObject slot: anObject class instSize + index from: old to: (anObject basicAt: index) ]
		ifFalse: [ changes object: anObject element: index from: old to: (anObject basicAt: index) ]
]

{ #category : 'primitives - elements' }
ILMachine >> wroteAt: index of: anObject from: old [
	"index counts the variables of anObject, then its elements"

	anObject class isPointers ifFalse: [ ^ self wrote: index of: anObject from: old ].
	logging ifTrue: [ log write: anObject slot: index ].
	changes
		object: anObject
		slot: index
		from: old
		to: (self object: anObject instVarAt: index)
]
