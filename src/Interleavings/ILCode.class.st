"
I am the code of one compiled method or block, decoded once so that an `ILMachine` can run it fast.

The machine reads three arrays at the index of a bytecode: the message it sends to itself, the argument of this message, and the index of the next bytecode.

```smalltalk
(ILCode on: Object >> #yourself library: ILLibrary new) instructions
```

I also know how the method is entered: the `handler` is the message that runs its primitive, or nil when it has none, and `switchable` says whether the virtual machine of Pharo can switch processes as the method begins.
"
Class {
	#name : 'ILCode',
	#superclass : 'Object',
	#instVars : [
		'method',
		'selectors',
		'operands',
		'nexts',
		'initialPC',
		'frameSize',
		'numTemps',
		'numArgs',
		'primitive',
		'handler',
		'switchable'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'instance creation' }
ILCode class >> on: aCompiledCode library: aLibrary [

	^ self new
		  on: aCompiledCode library: aLibrary;
		  yourself
]

{ #category : 'private' }
ILCode >> at: aPC put: aSelector with: anOperand next: nextPC [

	selectors at: aPC put: aSelector.
	operands at: aPC put: anOperand.
	nexts at: aPC put: nextPC
]

{ #category : 'accessing' }
ILCode >> bodyPC [
	"Where my own bytecodes begin, after the one that calls the primitive"

	^ primitive = 0
		  ifTrue: [ initialPC ]
		  ifFalse: [ initialPC + 3 ]
]

{ #category : 'private' }
ILCode >> decodeAt: start with: aLibrary [
	"Decode the instruction at start, with the extensions before it. Answer where the next one begins"

	| at byte extA extB |
	at := start.
	extA := extB := 0.
	[ (byte := method at: at) between: 16rE0 and: 16rE1 ] whileTrue: [
			| value |
			value := method at: at + 1.
			byte = 16rE0
				ifTrue: [ extA := (extA bitShift: 8) + value ]
				ifFalse: [
						extB := (extB = 0 and: [ value > 127 ])
							        ifTrue: [ value - 256 ]
							        ifFalse: [ (extB bitShift: 8) + value ] ].
			at := at + 2 ].
	byte < 224 ifTrue: [
			self
				decodeByte: byte
				at: start
				next: at + 1
				extB: extB
				with: aLibrary.
			^ at + 1 ].
	byte < 248 ifTrue: [
			self
				decodeByte: byte
				with: (method at: at + 1)
				at: start
				next: at + 2
				extA: extA
				extB: extB
				with: aLibrary.
			^ at + 2 ].
	self
		decodeByte: byte
		with: (method at: at + 1)
		with: (method at: at + 2)
		at: start
		next: at + 3
		extA: extA.
	^ at + 3
]

{ #category : 'private' }
ILCode >> decodeByte: byte at: start next: next extB: extB with: aLibrary [
	"The instructions of one byte. EncoderForSistaV1 describes the set"

	byte < 16 ifTrue: [
			^ self
				  at: start
				  put: #pushReceiverVariable:
				  with: byte + 1
				  next: next ].
	byte < 32 ifTrue: [
			^ self
				  literalVariable: byte - 15
				  at: start
				  next: next
				  with: aLibrary ].
	byte < 64 ifTrue: [
			^ self
				  at: start
				  put: #pushConstant:
				  with: (method literalAt: byte - 31)
				  next: next ].
	byte < 76 ifTrue: [
			^ self
				  at: start
				  put: #pushTemporary:
				  with: byte - 63
				  next: next ].
	byte < 96 ifTrue: [
			^ self
				  decodeFixedByte: byte
				  at: start
				  next: next
				  extB: extB ].
	byte < 128 ifTrue: [ ^ self specialSend: byte - 95 at: start next: next ].
	byte < 176 ifTrue: [
			^ self
				  send: (method literalAt: byte \\ 16 + 1)
				  numArgs: byte // 16 - 8
				  at: start
				  next: next ].
	self decodeJumpOrPop: byte at: start next: next
]

{ #category : 'private' }
ILCode >> decodeByte: byte with: argument at: start next: next extA: extA extB: extB with: aLibrary [
	"The instructions of two bytes"

	| index |
	index := (extA bitShift: 8) + argument + 1.
	byte = 226 ifTrue: [
			^ self
				  at: start
				  put: #pushReceiverVariable:
				  with: index
				  next: next ].
	byte = 227 ifTrue: [
			^ self
				  literalVariable: index
				  at: start
				  next: next
				  with: aLibrary ].
	byte = 228 ifTrue: [
			^ self
				  at: start
				  put: #pushConstant:
				  with: (method literalAt: index)
				  next: next ].
	byte = 229 ifTrue: [
			^ self
				  at: start
				  put: #pushTemporary:
				  with: argument + 1
				  next: next ].
	byte = 231 ifTrue: [
			^ argument < 128
				  ifTrue: [
						  self
							  at: start
							  put: #pushNewArray:
							  with: argument
							  next: next ]
				  ifFalse: [
						  self
							  at: start
							  put: #pushArrayOf:
							  with: argument - 128
							  next: next ] ].
	byte = 232 ifTrue: [
			^ self
				  at: start
				  put: #pushConstant:
				  with: (extB bitShift: 8) + argument
				  next: next ].
	byte = 233 ifTrue: [
			^ self
				  at: start
				  put: #pushConstant:
				  with: (Character value: (extB bitShift: 8) + argument)
				  next: next ].
	(byte between: 234 and: 235) ifTrue: [
			^ self
				  longSend: byte
				  with: argument
				  at: start
				  next: next
				  extA: extA
				  extB: extB ].
	byte = 237 ifTrue: [ ^ self jump: (extB bitShift: 8) + argument at: start next: next ].
	byte = 238 ifTrue: [
			^ self
				  at: start
				  put: #jumpIfTrue:
				  with: next + (extB bitShift: 8) + argument
				  next: next ].
	byte = 239 ifTrue: [
			^ self
				  at: start
				  put: #jumpIfFalse:
				  with: next + (extB bitShift: 8) + argument
				  next: next ].
	self
		decodeStore: byte
		with: argument
		at: start
		next: next
		index: index
]

{ #category : 'private' }
ILCode >> decodeByte: byte with: first with: second at: start next: next extA: extA [
	"The instructions of three bytes. The place of a variable in a remote vector takes 8 bits for each of its two parts"

	| remote |
	remote := (first + 1 bitShift: 8) + second + 1.
	byte = 248 ifTrue: [
			^ self
				  at: start
				  put: #skip:
				  with: nil
				  next: next ].
	byte = 249 ifTrue: [
			| template |
			template := ILClosureTemplate new
				            block: (method literalAt: (extA bitShift: 8) + first + 1);
				            numCopied: (second bitAnd: 16r3F);
				            receiverOnStack: (second bitAnd: 16r40) ~= 0;
				            ignoresOuterContext: (second bitAnd: 16r80) ~= 0;
				            yourself.
			^ self
				  at: start
				  put: #pushClosure:
				  with: template
				  next: next ].
	byte = 251 ifTrue: [
			^ self
				  at: start
				  put: #pushRemote:
				  with: remote
				  next: next ].
	byte = 252 ifTrue: [
			^ self
				  at: start
				  put: #storeIntoRemote:
				  with: remote
				  next: next ].
	byte = 253 ifTrue: [
			^ self
				  at: start
				  put: #popIntoRemote:
				  with: remote
				  next: next ].
	self
		at: start
		put: #unknownBytecode:
		with: byte
		next: next
]

{ #category : 'private' }
ILCode >> decodeFixedByte: byte at: start next: next extB: extB [
	"The instructions whose argument, if any, is part of their meaning"

	byte = 76 ifTrue: [
			^ self
				  at: start
				  put: #pushReceiver:
				  with: nil
				  next: next ].
	byte < 82 ifTrue: [
			^ self
				  at: start
				  put: #pushConstant:
				  with: (#( true false nil 0 1 ) at: byte - 76)
				  next: next ].
	byte = 82 ifTrue: [
			| push |
			push := extB = 0
				        ifTrue: [ #pushThisContext: ]
				        ifFalse: [ #pushThisProcess: ].
			^ self
				  at: start
				  put: push
				  with: nil
				  next: next ].
	byte = 83 ifTrue: [
			^ self
				  at: start
				  put: #duplicate:
				  with: nil
				  next: next ].
	byte = 88 ifTrue: [
			^ self
				  at: start
				  put: #returnReceiver:
				  with: nil
				  next: next ].
	(byte between: 89 and: 91) ifTrue: [
			^ self
				  at: start
				  put: #returnConstant:
				  with: (#( true false nil ) at: byte - 88)
				  next: next ].
	byte = 92 ifTrue: [
			^ self
				  at: start
				  put: #returnTop:
				  with: nil
				  next: next ].
	byte = 93 ifTrue: [
			^ self
				  at: start
				  put: #blockReturnConstant:
				  with: nil
				  next: next ].
	byte = 94 ifTrue: [
			^ self
				  at: start
				  put: #blockReturnTop:
				  with: nil
				  next: next ].
	byte = 95 ifTrue: [
			^ self
				  at: start
				  put: #skip:
				  with: nil
				  next: next ].
	self
		at: start
		put: #unknownBytecode:
		with: byte
		next: next
]

{ #category : 'private' }
ILCode >> decodeJumpOrPop: byte at: start next: next [

	byte < 184 ifTrue: [ ^ self jump: byte - 175 at: start next: next ].
	byte < 192 ifTrue: [
			^ self
				  at: start
				  put: #jumpIfTrue:
				  with: next + byte - 183
				  next: next ].
	byte < 200 ifTrue: [
			^ self
				  at: start
				  put: #jumpIfFalse:
				  with: next + byte - 191
				  next: next ].
	byte < 208 ifTrue: [
			^ self
				  at: start
				  put: #popIntoReceiverVariable:
				  with: byte - 199
				  next: next ].
	byte < 216 ifTrue: [
			^ self
				  at: start
				  put: #popIntoTemporary:
				  with: byte - 207
				  next: next ].
	byte = 216 ifTrue: [
			^ self
				  at: start
				  put: #pop:
				  with: nil
				  next: next ].
	self
		at: start
		put: #unknownBytecode:
		with: byte
		next: next
]

{ #category : 'private' }
ILCode >> decodeStore: byte with: argument at: start next: next index: index [

	byte = 240 ifTrue: [
			^ self
				  at: start
				  put: #popIntoReceiverVariable:
				  with: index
				  next: next ].
	byte = 241 ifTrue: [
			^ self
				  at: start
				  put: #popIntoLiteralVariable:
				  with: (method literalAt: index)
				  next: next ].
	byte = 242 ifTrue: [
			^ self
				  at: start
				  put: #popIntoTemporary:
				  with: argument + 1
				  next: next ].
	byte = 243 ifTrue: [
			^ self
				  at: start
				  put: #storeIntoReceiverVariable:
				  with: index
				  next: next ].
	byte = 244 ifTrue: [
			^ self
				  at: start
				  put: #storeIntoLiteralVariable:
				  with: (method literalAt: index)
				  next: next ].
	byte = 245 ifTrue: [
			^ self
				  at: start
				  put: #storeIntoTemporary:
				  with: argument + 1
				  next: next ].
	self
		at: start
		put: #unknownBytecode:
		with: byte
		next: next
]

{ #category : 'private' }
ILCode >> decodeWith: aLibrary [

	| pc end |
	pc := initialPC.
	end := method endPC.
	selectors := Array new: end.
	operands := Array new: end.
	nexts := Array new: end.
	[ pc <= end ] whileTrue: [ pc := self decodeAt: pc with: aLibrary ]
]

{ #category : 'accessing' }
ILCode >> frameSize [

	^ frameSize
]

{ #category : 'accessing' }
ILCode >> handler [
	"The message with which a machine runs my primitive, or nil when I have none"

	^ handler
]

{ #category : 'accessing' }
ILCode >> initialPC [

	^ initialPC
]

{ #category : 'accessing' }
ILCode >> instructions [
	"What I am made of, for whoever wants to read it"

	^ (1 to: selectors size)
		  select: [ :index | (selectors at: index) isNotNil ]
		  thenCollect: [ :index | index -> ((selectors at: index) -> (operands at: index)) ]
]

{ #category : 'private' }
ILCode >> jump: distance at: start next: next [
	"The virtual machine can switch processes as a loop goes back, and at no other jump"

	self
		at: start
		put: (distance < 0
				 ifTrue: [ #loopTo: ]
				 ifFalse: [ #jumpTo: ])
		with: next + distance
		next: next
]

{ #category : 'private' }
ILCode >> literalVariable: index at: start next: next with: aLibrary [
	"A class is read on almost every line and does not change. It is not worth watching, unlike any other global"

	| binding push |
	binding := aLibrary bindingFor: (method literalAt: index).
	push := (aLibrary isDelayBinding: binding)
		        ifTrue: [ #pushDelayScheduler: ]
		        ifFalse: [
				        (aLibrary isConstant: binding)
					        ifTrue: [ #pushValueOf: ]
					        ifFalse: [ #pushLiteralVariable: ] ].
	self
		at: start
		put: push
		with: binding
		next: next
]

{ #category : 'private' }
ILCode >> longSend: byte with: argument at: start next: next extA: extA extB: extB [
	"An extension of 64 or more marks a send to super that starts in the class on the stack"

	| selector count |
	selector := method literalAt: (extA bitShift: 5) + (argument // 8) + 1.
	extB >= 64 ifTrue: [
			^ self
				  at: start
				  put: #sendDirectedSuper:
				  with: (ILSend selector: selector numArgs: (extB - 64 bitShift: 3) + (argument \\ 8))
				  next: next ].
	count := (extB bitShift: 3) + (argument \\ 8).
	byte = 234 ifTrue: [
			^ self
				  send: selector
				  numArgs: count
				  at: start
				  next: next ].
	self
		at: start
		put: #sendSuper:
		with: (ILSend selector: selector numArgs: count from: method methodClass superclass)
		next: next
]

{ #category : 'accessing' }
ILCode >> method [

	^ method
]

{ #category : 'accessing' }
ILCode >> nexts [

	^ nexts
]

{ #category : 'accessing' }
ILCode >> numArgs [

	^ numArgs
]

{ #category : 'accessing' }
ILCode >> numTemps [

	^ numTemps
]

{ #category : 'initialization' }
ILCode >> on: aCompiledCode library: aLibrary [

	method := aCompiledCode.
	initialPC := aCompiledCode initialPC.
	frameSize := aCompiledCode frameSize.
	numTemps := aCompiledCode numTemps.
	numArgs := aCompiledCode numArgs.
	primitive := aCompiledCode primitive.
	handler := aLibrary handlerFor: aCompiledCode.
	switchable := primitive ~= 198 and: [ aCompiledCode isCompiledBlock not ].
	self decodeWith: aLibrary
]

{ #category : 'accessing' }
ILCode >> operands [

	^ operands
]

{ #category : 'accessing' }
ILCode >> primitive [

	^ primitive
]

{ #category : 'accessing' }
ILCode >> selectors [

	^ selectors
]

{ #category : 'private' }
ILCode >> send: selector numArgs: count at: start next: next [

	self
		at: start
		put: #send:
		with: (ILSend selector: selector numArgs: count)
		next: next
]

{ #category : 'private' }
ILCode >> specialSend: index at: start next: next [
	"The virtual machine answers some of these itself: identity and class always, arithmetic when both are small integers"

	| selector fast |
	selector := Smalltalk specialSelectorAt: index.
	fast := #( #sendAdd: #sendSubtract: #sendLess: #sendGreater: #sendLessOrEqual: #sendGreaterOrEqual: #sendEqual: #sendNotEqual:
	           nil nil nil nil nil nil nil nil #sendAt: #sendAtPut: nil nil nil nil #identical: #classOf: #notIdentical:
	           nil nil nil nil nil nil nil ) at: index.
	self
		at: start
		put: (fast ifNil: [ #send: ])
		with: (ILSend selector: selector numArgs: (Smalltalk specialNargsAt: index))
		next: next
]

{ #category : 'testing' }
ILCode >> storesErrorCode [
	"Whether my first bytecode puts the error code of the primitive in a variable"

	^ (method at: self bodyPC) = 245
]

{ #category : 'testing' }
ILCode >> switchable [
	"The virtual machine never switches processes as `ensure:` and `ifCurtailed:` begin. For a block it depends on the message that evaluates it, so the primitive of that message decides"

	^ switchable
]
