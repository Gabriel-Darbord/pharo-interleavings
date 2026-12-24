"
I am one place in the code that sends a message. I remember the class of the last receiver and the code it led to, so that the next send to the same class needs no lookup.

`startClass` is the class where the lookup starts for a send to `super`, and nil for any other send.
"
Class {
	#name : 'ILSend',
	#superclass : 'Object',
	#instVars : [
		'selector',
		'numArgs',
		'startClass',
		'cachedClass',
		'cachedCode'
	],
	#category : 'Interleavings-Machine',
	#package : 'Interleavings',
	#tag : 'Machine'
}

{ #category : 'instance creation' }
ILSend class >> selector: aSelector numArgs: anInteger [

	^ self selector: aSelector numArgs: anInteger from: nil
]

{ #category : 'instance creation' }
ILSend class >> selector: aSelector numArgs: anInteger from: aClass [
	"aClass is where the lookup starts for a send to super"

	^ self new
		  selector: aSelector numArgs: anInteger from: aClass;
		  yourself
]

{ #category : 'accessing' }
ILSend >> cachedClass [

	^ cachedClass
]

{ #category : 'accessing' }
ILSend >> cachedCode [

	^ cachedCode
]

{ #category : 'accessing' }
ILSend >> numArgs [

	^ numArgs
]

{ #category : 'accessing' }
ILSend >> remember: aCode for: aClass [

	cachedCode := aCode.
	cachedClass := aClass
]

{ #category : 'accessing' }
ILSend >> selector [

	^ selector
]

{ #category : 'accessing' }
ILSend >> selector: aSelector numArgs: anInteger from: aClass [

	selector := aSelector.
	numArgs := anInteger.
	startClass := aClass
]

{ #category : 'accessing' }
ILSend >> startClass [

	^ startClass
]
