"
I am a schedule that the search has still to try: the switches of my `parent`, then one more. Many paths have the same beginning, so they share it.
"
Class {
	#name : 'ILPath',
	#superclass : 'Object',
	#instVars : [
		'parent',
		'switch'
	],
	#category : 'Interleavings-Search',
	#package : 'Interleavings',
	#tag : 'Search'
}

{ #category : 'instance creation' }
ILPath class >> parent: aPath switch: anILSwitch [
	^ self new
		  parent: aPath switch: anILSwitch;
		  yourself
]

{ #category : 'accessing' }
ILPath >> asSwitches: count [
	"An array of my count switches, the first one first"

	| switches path |
	switches := Array new: count.
	path := self.
	count to: 1 by: -1 do: [ :index |
		switches at: index put: path switch.
		path := path parent ].
	^ switches
]

{ #category : 'accessing' }
ILPath >> parent [
	^ parent
]

{ #category : 'accessing' }
ILPath >> parent: aPath switch: anILSwitch [
	parent := aPath.
	switch := anILSwitch
]

{ #category : 'accessing' }
ILPath >> switch [
	^ switch
]
