"
I hold the schedules with the same number of switches that the search has still to try, and say which comes next.

First come those that do something new: they interrupt a process at a place in the code where it was not yet interrupted in favour of the same other process. The others follow in the order in which they were found. All are tried in the end, so this only helps to find a bug earlier when many processes do the same.
"
Class {
	#name : 'ILAgenda',
	#superclass : 'Object',
	#instVars : [
		'firsts',
		'fans',
		'sites',
		'added',
		'hasFan'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'adding' }
ILAgenda >> add: aPath [

	firsts add: aPath
]

{ #category : 'adding' }
ILAgenda >> addAfter: aPath choicesIn: aScheduler [
	"The switches that can be made now, after those of aPath"

	| site old |
	site := self siteOf: aScheduler.
	added := 0.
	old := OrderedCollection new.
	aScheduler candidates withIndexDo: [ :each :choice |
			| label |
			label := each ifNotNil: [ each label ].
			(site includes: label)
				ifTrue: [ old add: choice ]
				ifFalse: [
						site add: label.
						added := added + 1.
						firsts add: (self fanAfter: aPath in: aScheduler choices: { choice }) removeFirst ] ].
	hasFan := old isNotEmpty.
	hasFan ifTrue: [ fans add: (self fanAfter: aPath in: aScheduler choices: old asArray) ]
]

{ #category : 'private' }
ILAgenda >> fanAfter: aPath in: aScheduler choices: anArray [

	^ ILFan
		  parent: aPath
		  point: aScheduler point
		  code: aScheduler code
		  choices: anArray
]

{ #category : 'initialization' }
ILAgenda >> initialize [

	super initialize.
	firsts := OrderedCollection new.
	fans := OrderedCollection new.
	sites := IdentityDictionary new.
	added := 0.
	hasFan := false
]

{ #category : 'testing' }
ILAgenda >> isEmpty [

	^ firsts isEmpty and: [ fans isEmpty ]
]

{ #category : 'accessing' }
ILAgenda >> removeFirst [

	| path |
	firsts ifNotEmpty: [ ^ firsts removeFirst ].
	path := fans first removeFirst.
	fans first isEmpty ifTrue: [ fans removeFirst ].
	^ path
]

{ #category : 'private' }
ILAgenda >> siteOf: aScheduler [
	"The labels of those that got the turn here. Two places are the same when the method is, and the message that called it"

	| context caller |
	context := aScheduler context.
	caller := context sender ifNil: [ context ].
	^ ((sites at: context compiledCode ifAbsentPut: [ IdentityDictionary new ])
		   at: caller compiledCode
		   ifAbsentPut: [ Dictionary new ]) at: caller pc ifAbsentPut: [ Set new ]
]

{ #category : 'adding' }
ILAgenda >> withdraw [
	"Forget the choices that were added last"

	firsts removeLast: added.
	hasFan ifTrue: [ fans removeLast ].
	added := 0.
	hasFan := false
]
