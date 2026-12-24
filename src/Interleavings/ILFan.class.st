"
I am several schedules that the search has still to try. They are the same up to one place, my `point`, where each gives the turn to another process: my `choices`. A test with many processes has a great many of these, so I make an `ILPath` of one only when its turn comes.
"
Class {
	#name : 'ILFan',
	#superclass : 'Object',
	#instVars : [
		'parent',
		'point',
		'code',
		'choices',
		'next'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'instance creation' }
ILFan class >> parent: aPath point: anInteger code: aCompiledCode choices: aCollection [

	^ self new
		  parent: aPath
		  point: anInteger
		  code: aCompiledCode
		  choices: aCollection;
		  yourself
]

{ #category : 'testing' }
ILFan >> isEmpty [

	^ next > choices size
]

{ #category : 'initialization' }
ILFan >> parent: aPath point: anInteger code: aCompiledCode choices: aCollection [

	parent := aPath.
	point := anInteger.
	code := aCompiledCode.
	choices := aCollection.
	next := 1
]

{ #category : 'accessing' }
ILFan >> pathWith: choice [

	^ ILPath parent: parent switch: (ILSwitch point: point choice: choice code: code)
]

{ #category : 'accessing' }
ILFan >> removeFirst [

	next := next + 1.
	^ self pathWith: (choices at: next - 1)
]
