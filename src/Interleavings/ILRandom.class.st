"
I make random numbers that depend on my seed alone, and not on the version of Pharo as those of `Random` do.

I am the generator of Lehmer with the factor 48271 (Park, Miller and Stockmeyer, 1993).

```smalltalk
(ILRandom seed: 42) atMost: 6
```
"
Class {
	#name : 'ILRandom',
	#superclass : 'Object',
	#instVars : [
		'state'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'instance creation' }
ILRandom class >> seed: anInteger [
	^ self new
		  seed: anInteger;
		  yourself
]

{ #category : 'accessing' }
ILRandom >> atMost: anInteger [
	"A number between 1 and anInteger"

	^ self next \\ anInteger + 1
]

{ #category : 'accessing' }
ILRandom >> next [
	"A number between 1 and 2147483646"

	^ state := state * 48271 \\ 2147483647
]

{ #category : 'accessing' }
ILRandom >> seed: anInteger [
	"0 would only ever give 0"

	state := anInteger abs \\ 2147483646 + 1
]
