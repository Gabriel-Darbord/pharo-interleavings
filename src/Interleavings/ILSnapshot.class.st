"
I hold a copy of an object, to find out what a primitive of a plugin wrote to it.

```smalltalk
| text snapshot |
text := 'Hello' copy.
snapshot := (ILSnapshot of: text) first.
text translateToLowercase.
snapshot changesDo: [ :object :index :old | old ] ""once, with 1 and $H asInteger""
```
"
Class {
	#name : 'ILSnapshot',
	#superclass : 'Object',
	#instVars : [
		'object',
		'copy'
	],
	#category : 'Interleavings-Memory',
	#package : 'Interleavings',
	#tag : 'Memory'
}

{ #category : 'testing' }
ILSnapshot class >> isWritable: aClass [
	"A context belongs to one process, and nothing writes to a class or to code through a plugin"

	aClass isImmediateClass ifTrue: [ ^ false ].
	^ {
		  Context.
		  Behavior.
		  CompiledCode } noneSatisfy: [ :each | aClass includesBehavior: each ]
]

{ #category : 'instance creation' }
ILSnapshot class >> of: anObject [
	"What anObject is made of now, and the strings and arrays of numbers it holds"

	| class |
	class := anObject class.
	(self isWritable: class) ifFalse: [ ^ #(  ) ].
	^ Array streamContents: [ :stream |
			  stream nextPut: (self new
					   object: anObject;
					   yourself).
			  class isPointers ifTrue: [
					  1 to: class instSize + anObject basicSize do: [ :index |
							  | part |
							  part := thisContext object: anObject instVarAt: index.
							  (part class isPointers not and: [ self isWritable: part class ]) ifTrue: [
									  stream nextPut: (self new
											   object: part;
											   yourself) ] ] ] ]
]

{ #category : 'comparing' }
ILSnapshot >> changesDo: aBlock [
	"aBlock gets my object, the index and the old value of each place that has another value now"

	object class isPointers ifFalse: [
			^ 1 to: copy basicSize do: [ :index |
					  | old |
					  old := copy basicAt: index.
					  (object basicAt: index) = old ifFalse: [ aBlock value: object value: index value: old ] ] ].
	1 to: object class instSize + copy basicSize do: [ :index |
			| old |
			old := thisContext object: copy instVarAt: index.
			(thisContext object: object instVarAt: index) == old ifFalse: [ aBlock value: object value: index value: old ] ]
]

{ #category : 'accessing' }
ILSnapshot >> object [

	^ object
]

{ #category : 'initialization' }
ILSnapshot >> object: anObject [
	"Not with a message to anObject, which may have another idea of a copy"

	object := anObject.
	copy := anObject tryPrimitive: 148 withArgs: #(  )
]
